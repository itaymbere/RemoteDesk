use std::env;

#[derive(Clone, Debug)]
pub struct Config {
    pub server_url: String,
    pub host_id: String,
    pub host_name: String,
    pub host_token: String,
    pub log_file: String,
}

impl Config {
    pub fn default_log_file() -> String {
        #[cfg(target_os = "macos")]
        {
            if let Ok(home) = env::var("HOME") {
                let trimmed = home.trim();
                if !trimmed.is_empty() {
                    return format!("{trimmed}/Library/Logs/RemoteDeskIT/agent.log");
                }
            }
            "/tmp/remotedesk-agent.log".to_string()
        }
        #[cfg(not(target_os = "macos"))]
        {
            env::temp_dir()
                .join("remotedesk-agent.log")
                .to_string_lossy()
                .into_owned()
        }
    }

    pub fn from_env() -> Self {
        let mut server_url = "http://localhost:8080/api.php".to_string();
        let mut host_id = "debian-host-01".to_string();
        let mut host_name = String::new();
        let mut host_token = "changeme-token".to_string();

        let cfg_path = env::current_exe()
            .ok()
            .and_then(|p| p.parent().map(|d| d.join("agent_config.json")))
            .filter(|p| p.is_file())
            .unwrap_or_else(|| std::path::PathBuf::from("agent_config.json"));

        if let Ok(text) = std::fs::read_to_string(cfg_path) {
            if let Ok(val) = serde_json::from_str::<serde_json::Value>(&text) {
                if let Some(v) = val.get("server_url").and_then(|x| x.as_str()).map(str::trim).filter(|s| !s.is_empty()) {
                    server_url = v.to_string();
                }
                if let Some(v) = val.get("host_id").and_then(|x| x.as_str()).map(str::trim).filter(|s| !s.is_empty()) {
                    host_id = v.to_string();
                }
                if let Some(v) = val.get("host_name").and_then(|x| x.as_str()).map(str::trim).filter(|s| !s.is_empty()) {
                    host_name = v.to_string();
                }
                if let Some(v) = val.get("host_token").and_then(|x| x.as_str()).map(str::trim).filter(|s| !s.is_empty()) {
                    host_token = v.to_string();
                }
            }
        }

        if let Ok(v) = env::var("SERVER_URL") { server_url = v; }
        if let Ok(v) = env::var("HOST_ID") { host_id = v; }
        if let Ok(v) = env::var("HOST_NAME") { host_name = v; }
        if host_name.is_empty() { host_name = host_id.clone(); }
        if let Ok(v) = env::var("HOST_TOKEN") { host_token = v; }
        let log_file = env::var("LOG_FILE")
            .ok()
            .map(|v| v.trim().to_string())
            .filter(|v| !v.is_empty())
            .unwrap_or_else(Self::default_log_file);

        Self {
            server_url,
            host_id,
            host_name,
            host_token,
            log_file,
        }
    }

    pub fn os_name() -> &'static str {
        if cfg!(target_os = "macos") {
            "macOS 27"
        } else if cfg!(target_os = "linux") {
            "Debian 13"
        } else {
            env::consts::OS
        }
    }
}
