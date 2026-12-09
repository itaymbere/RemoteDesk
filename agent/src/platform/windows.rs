use anyhow::{Context, Result};
use bytes::Bytes;
use serde::Deserialize;
use std::process::Command;
use std::sync::{Arc, OnceLock};
use std::time::Duration;
use tokio::io::AsyncReadExt;
use tokio::process::Command as TokioCommand;
use tracing::{debug, info};
use webrtc::media::Sample;
use webrtc::track::track_local::track_local_static_sample::TrackLocalStaticSample;

#[derive(Debug, Deserialize)]
#[serde(tag = "type")]
enum InputEvent {
    #[serde(rename = "mousemove")]
    MouseMove { x: f64, y: f64 },
    #[serde(rename = "mousedown")]
    MouseDown { button: u8 },
    #[serde(rename = "mouseup")]
    MouseUp { button: u8 },
    #[serde(rename = "wheel")]
    Wheel { #[serde(rename = "deltaY")] delta_y: f64 },
    #[serde(rename = "keydown")]
    KeyDown { key: String },
    #[serde(rename = "keyup")]
    KeyUp { #[allow(dead_code)] key: String },
}

fn screen_resolution() -> (f64, f64) {
    static RES: OnceLock<(f64, f64)> = OnceLock::new();
    *RES.get_or_init(|| {
        unsafe {
            let w = windows_sys::Win32::UI::WindowsAndMessaging::GetSystemMetrics(
                windows_sys::Win32::UI::WindowsAndMessaging::SM_CXSCREEN,
            );
            let h = windows_sys::Win32::UI::WindowsAndMessaging::GetSystemMetrics(
                windows_sys::Win32::UI::WindowsAndMessaging::SM_CYSCREEN,
            );
            if w > 0 && h > 0 {
                return (w as f64, h as f64);
            }
        }
        (1920.0, 1080.0)
    })
}

/// Captura de tela no Windows 10 via ffmpeg (gdigrab) -> VP8 IVF.
pub async fn stream_screen(video_track: Arc<TrackLocalStaticSample>) -> Result<()> {
    info!("Iniciando captura Windows 10 via ffmpeg (gdigrab) -> VP8...");

    let mut child = TokioCommand::new("ffmpeg")
        .args([
            "-f", "gdigrab",
            "-framerate", "30",
            "-i", "desktop",
            "-pix_fmt", "yuv420p",
            "-c:v", "libvpx",
            "-b:v", "1500k",
            "-deadline", "realtime",
            "-cpu-used", "8",
            "-f", "ivf",
            "-",
        ])
        .stdout(std::process::Stdio::piped())
        .stderr(std::process::Stdio::null())
        .kill_on_drop(true)
        .spawn()
        .context("Falha ao iniciar ffmpeg (verifique se está no PATH)")?;

    let mut stdout = child.stdout.take().context("Sem stdout do ffmpeg")?;

    let mut ivf_header = [0u8; 32];
    stdout.read_exact(&mut ivf_header).await?;

    let mut frame_hdr = [0u8; 12];
    while stdout.read_exact(&mut frame_hdr).await.is_ok() {
        let frame_size = u32::from_le_bytes([
            frame_hdr[0],
            frame_hdr[1],
            frame_hdr[2],
            frame_hdr[3],
        ]) as usize;

        let mut frame_data = vec![0u8; frame_size];
        if stdout.read_exact(&mut frame_data).await.is_err() {
            break;
        }

        let sample = Sample {
            data: Bytes::from(frame_data),
            duration: Duration::from_millis(33),
            ..Default::default()
        };

        if let Err(e) = video_track.write_sample(&sample).await {
            debug!("Erro ao enviar sample VP8: {e}");
            break;
        }
    }

    let _ = child.kill().await;
    Ok(())
}

/// Injeção de mouse/teclado no Windows 10/11 via Win32 API nativa (SetCursorPos / mouse_event).
pub fn inject_input(event_json: &str) -> Result<()> {
    use windows_sys::Win32::UI::Input::KeyboardAndMouse::{
        mouse_event, MOUSEEVENTF_LEFTDOWN, MOUSEEVENTF_LEFTUP, MOUSEEVENTF_RIGHTDOWN,
        MOUSEEVENTF_RIGHTUP, MOUSEEVENTF_WHEEL,
    };
    use windows_sys::Win32::UI::WindowsAndMessaging::SetCursorPos;

    let evt: InputEvent = serde_json::from_str(event_json)?;
    match evt {
        InputEvent::MouseMove { x, y } => {
            let (w, h) = screen_resolution();
            let px = (x.clamp(0.0, 1.0) * w) as i32;
            let py = (y.clamp(0.0, 1.0) * h) as i32;
            unsafe { SetCursorPos(px, py); }
        }
        InputEvent::MouseDown { button } => {
            let flag = if button == 2 { MOUSEEVENTF_RIGHTDOWN } else { MOUSEEVENTF_LEFTDOWN };
            unsafe { mouse_event(flag, 0, 0, 0, 0); }
        }
        InputEvent::MouseUp { button } => {
            let flag = if button == 2 { MOUSEEVENTF_RIGHTUP } else { MOUSEEVENTF_LEFTUP };
            unsafe { mouse_event(flag, 0, 0, 0, 0); }
        }
        InputEvent::Wheel { delta_y } => {
            let amount: i32 = if delta_y < 0.0 { 120 } else { -120 };
            unsafe { mouse_event(MOUSEEVENTF_WHEEL, 0, 0, amount as u32, 0); }
        }
        InputEvent::KeyDown { key } => {
            let escaped = key.replace('\'', "''");
            let script = format!(
                "Add-Type -AssemblyName System.Windows.Forms; [System.Windows.Forms.SendKeys]::SendWait('{escaped}')"
            );
            let _ = Command::new("powershell").args(["-NoProfile", "-Command", &script]).spawn();
        }
        InputEvent::KeyUp { .. } => {}
    }
    Ok(())
}
