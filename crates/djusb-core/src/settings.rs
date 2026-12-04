//! Settings saved off the USB, in the contract's JSON object.
//!
//! A missing file is the default. Unknown fields are kept, so a newer version
//! of the file still loads. The volume is never written.

use std::collections::BTreeMap;
use std::fs::{self, File, OpenOptions};
use std::io::{self, Write};
use std::path::{Path, PathBuf};

use serde_json::{Map, Value};

/// Custom playlist orders and the other saved preferences.
#[derive(Debug, Clone, PartialEq)]
pub struct Settings {
    orders: BTreeMap<String, Vec<String>>,
    energy_flow_open: bool,
    /// Loudest playback level, from 0 to 1. The desktop does not set this.
    volume_limit: f32,
    /// Wall-display colour id. `"green"` is the phosphor and is left out of the file.
    display_color: String,
    /// Speaker to connect on boot. Missing until one is chosen from the list.
    bluetooth_speaker: Option<BluetoothSpeaker>,
    /// Fields this version does not use, kept for the next save.
    extra: Map<String, Value>,
}

impl Default for Settings {
    fn default() -> Self {
        Self {
            orders: BTreeMap::new(),
            energy_flow_open: false,
            volume_limit: 1.0,
            display_color: "green".to_string(),
            bluetooth_speaker: None,
            extra: Map::new(),
        }
    }
}

/// The speaker the wall player connects when it starts.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct BluetoothSpeaker {
    address: String,
    name: String,
}

impl BluetoothSpeaker {
    /// `address` is six hex bytes, with or without separators. A blank name
    /// is stored as the address, so the list always has something to show.
    #[must_use]
    pub fn new(address: &str, name: &str) -> Option<Self> {
        let address = canonical_address(address)?;
        let trimmed = name.trim();
        let name = if trimmed.is_empty() {
            address.clone()
        } else {
            trimmed.to_string()
        };
        Some(Self { address, name })
    }

    #[must_use]
    pub fn address(&self) -> &str {
        &self.address
    }

    #[must_use]
    pub fn name(&self) -> &str {
        &self.name
    }
}

impl Settings {
    #[must_use]
    pub fn new() -> Self {
        Self::default()
    }

    /// Reads the file. A missing file is the default settings.
    pub fn load(path: &Path) -> Result<Self, SettingsError> {
        match fs::read_to_string(path) {
            Ok(text) => Self::from_json(&text),
            Err(error) if error.kind() == io::ErrorKind::NotFound => Ok(Self::new()),
            Err(error) => Err(SettingsError::Io(error)),
        }
    }

    /// Writes the file, creating the directory if it is missing.
    pub fn save(&self, path: &Path) -> Result<(), SettingsError> {
        if let Some(parent) = path.parent() {
            if !parent.as_os_str().is_empty() {
                fs::create_dir_all(parent)?;
            }
        }
        write_replacing(path, self.to_json().as_bytes())?;
        Ok(())
    }

    /// Reads one JSON object. Anything else is an error, so a broken file is not replaced.
    pub fn from_json(text: &str) -> Result<Self, SettingsError> {
        let value: Value =
            serde_json::from_str(text).map_err(|error| SettingsError::Format(error.to_string()))?;
        let Value::Object(mut map) = value else {
            return Err(SettingsError::Format(
                "settings are not a JSON object".to_string(),
            ));
        };
        let energy_flow_open = matches!(map.remove("energyFlowOpen"), Some(Value::Bool(true)));
        let volume_limit = unit_level(map.remove("volumeLimit"));
        let display_color = display_color_field(map.remove("displayColor"));
        let bluetooth_speaker = bluetooth_speaker_field(map.remove("bluetoothSpeaker"));
        let orders = match map.remove("customPlaylistOrders") {
            Some(Value::Object(entries)) => parse_orders(&entries),
            _ => BTreeMap::new(),
        };
        Ok(Self {
            orders,
            energy_flow_open,
            volume_limit,
            display_color,
            bluetooth_speaker,
            extra: map,
        })
    }

    #[must_use]
    pub fn to_json(&self) -> String {
        let mut orders = Map::new();
        for (key, ids) in &self.orders {
            orders.insert(
                key.clone(),
                Value::Array(ids.iter().cloned().map(Value::String).collect()),
            );
        }
        let mut map = Map::new();
        map.insert("customPlaylistOrders".to_string(), Value::Object(orders));
        map.insert(
            "energyFlowOpen".to_string(),
            Value::Bool(self.energy_flow_open),
        );
        if !is_full_level(self.volume_limit) {
            map.insert("volumeLimit".to_string(), json_level(self.volume_limit));
        }
        if self.display_color != "green" {
            map.insert(
                "displayColor".to_string(),
                Value::String(self.display_color.clone()),
            );
        }
        if let Some(speaker) = &self.bluetooth_speaker {
            let mut object = Map::new();
            object.insert(
                "address".to_string(),
                Value::String(speaker.address.clone()),
            );
            object.insert("name".to_string(), Value::String(speaker.name.clone()));
            map.insert("bluetoothSpeaker".to_string(), Value::Object(object));
        }
        for (key, value) in &self.extra {
            map.insert(key.clone(), value.clone());
        }
        let mut text =
            serde_json::to_string_pretty(&Value::Object(map)).unwrap_or_else(|_| "{}".to_string());
        text.push('\n');
        text
    }

    #[must_use]
    pub fn orders(&self) -> &BTreeMap<String, Vec<String>> {
        &self.orders
    }

    #[must_use]
    pub fn order(&self, key: &str) -> Option<&[String]> {
        self.orders.get(key).map(Vec::as_slice)
    }

    pub fn set_order(&mut self, key: impl Into<String>, track_ids: Vec<String>) {
        self.orders.insert(key.into(), track_ids);
    }

    pub fn reset_order(&mut self, key: &str) {
        self.orders.remove(key);
    }

    #[must_use]
    pub fn energy_flow_open(&self) -> bool {
        self.energy_flow_open
    }

    pub fn set_energy_flow_open(&mut self, open: bool) {
        self.energy_flow_open = open;
    }

    /// The loudest level the wall player will play, from 0 to 1.
    #[must_use]
    pub fn volume_limit(&self) -> f32 {
        self.volume_limit
    }

    /// Stores a level from 0 to 1. Anything else is brought inside that range,
    /// and a non-finite value means full volume.
    pub fn set_volume_limit(&mut self, limit: f32) {
        self.volume_limit = if limit.is_finite() {
            limit.clamp(0.0, 1.0)
        } else {
            1.0
        };
    }

    /// The wall display's colour. `"green"` is the phosphor. `"scan"` flows.
    #[must_use]
    pub fn display_color(&self) -> &str {
        &self.display_color
    }

    /// Stores a colour id. A blank id is the phosphor.
    pub fn set_display_color(&mut self, color: &str) {
        self.display_color = if color.is_empty() {
            "green".to_string()
        } else {
            color.to_string()
        };
    }

    /// The speaker connected from the pairing list, if one has been chosen.
    #[must_use]
    pub fn bluetooth_speaker(&self) -> Option<&BluetoothSpeaker> {
        self.bluetooth_speaker.as_ref()
    }

    /// Remembers a speaker, or clears it. `None` leaves the field out of the file.
    pub fn set_bluetooth_speaker(&mut self, speaker: Option<BluetoothSpeaker>) {
        self.bluetooth_speaker = speaker;
    }
}

#[derive(Debug)]
pub enum SettingsError {
    Io(std::io::Error),
    Format(String),
}

impl std::fmt::Display for SettingsError {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        match self {
            Self::Io(error) => write!(f, "{error}"),
            Self::Format(message) => write!(f, "{message}"),
        }
    }
}

impl std::error::Error for SettingsError {
    fn source(&self) -> Option<&(dyn std::error::Error + 'static)> {
        match self {
            Self::Io(error) => Some(error),
            Self::Format(_) => None,
        }
    }
}

/// Where the device keeps `settings.json`.
#[must_use]
pub fn settings_path() -> PathBuf {
    config_dir(
        current_host(),
        std::env::var("XDG_CONFIG_HOME").ok().as_deref(),
        std::env::var("APPDATA").ok().as_deref(),
        home_dir().as_deref(),
    )
    .join("djusb")
    .join("settings.json")
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Host {
    Windows,
    Mac,
    Other,
}

/// Six hex bytes, separators optional. Anything else is not an address.
fn canonical_address(text: &str) -> Option<String> {
    let hex: String = text.chars().filter(char::is_ascii_hexdigit).collect();
    if hex.len() != 12 {
        return None;
    }
    let hex = hex.to_ascii_uppercase();
    let mut address = String::with_capacity(17);
    for index in 0..6 {
        if index > 0 {
            address.push(':');
        }
        address.push_str(&hex[index * 2..index * 2 + 2]);
    }
    Some(address)
}

/// An object with a real address is kept. Anything else means no speaker.
fn bluetooth_speaker_field(value: Option<Value>) -> Option<BluetoothSpeaker> {
    let Some(Value::Object(map)) = value else {
        return None;
    };
    let Some(Value::String(address)) = map.get("address") else {
        return None;
    };
    let name = match map.get("name") {
        Some(Value::String(name)) => name.as_str(),
        _ => "",
    };
    BluetoothSpeaker::new(address, name)
}

/// A string is kept. Anything else, including a missing field, is the phosphor.
fn display_color_field(value: Option<Value>) -> String {
    match value {
        Some(Value::String(color)) if !color.is_empty() => color,
        _ => "green".to_string(),
    }
}

/// A finite number is clamped to 0..=1. Anything else means full volume.
fn unit_level(value: Option<Value>) -> f32 {
    let Some(Value::Number(number)) = value else {
        return 1.0;
    };
    let Some(level) = number.as_f64() else {
        return 1.0;
    };
    if !level.is_finite() {
        return 1.0;
    }
    level.clamp(0.0, 1.0) as f32
}

/// Full volume is left out of the file, so an older file keeps its shape.
fn is_full_level(level: f32) -> bool {
    (f64::from(level).clamp(0.0, 1.0) * 100.0).round() >= 100.0
}

/// Two decimal places, which is one percent.
fn json_level(level: f32) -> Value {
    let percent = (f64::from(level).clamp(0.0, 1.0) * 100.0)
        .round()
        .clamp(0.0, 100.0);
    let text = format!("{:.2}", percent / 100.0);
    text.parse::<serde_json::Number>()
        .map(Value::Number)
        .unwrap_or(Value::from(0))
}

fn parse_orders(entries: &Map<String, Value>) -> BTreeMap<String, Vec<String>> {
    let mut orders = BTreeMap::new();
    for (key, value) in entries {
        let Value::Array(values) = value else {
            continue;
        };
        let mut ids = Vec::with_capacity(values.len());
        let mut strings = true;
        for value in values {
            match value {
                Value::String(id) => ids.push(id.clone()),
                _ => strings = false,
            }
        }
        if strings {
            orders.insert(key.clone(), ids);
        }
    }
    orders
}

/// Replaces `path`. Windows cannot rename a file onto one that already exists.
///
/// The new file is flushed before the name changes, and the directory is
/// flushed after it. On the Pi the file lives in an image on the boot
/// partition, so a power cut after a plain write would keep the old colour.
fn write_replacing(path: &Path, bytes: &[u8]) -> io::Result<()> {
    let mut temporary = path.as_os_str().to_os_string();
    temporary.push(".tmp");
    let temporary = PathBuf::from(temporary);
    {
        let mut file = File::create(&temporary)?;
        file.write_all(bytes)?;
        file.sync_all()?;
    }
    let replaced = match fs::rename(&temporary, path) {
        Ok(()) => Ok(()),
        Err(_) if path.exists() => {
            fs::remove_file(path)?;
            fs::rename(&temporary, path).inspect_err(|_| {
                let _ = fs::remove_file(&temporary);
            })
        }
        Err(error) => {
            let _ = fs::remove_file(&temporary);
            Err(error)
        }
    };
    replaced?;
    commit_storage(path)
}

/// Makes `path` survive the power cable being pulled.
fn commit_storage(path: &Path) -> io::Result<()> {
    // A read-only handle cannot be flushed on Windows.
    let file = OpenOptions::new().write(true).open(path)?;
    file.sync_all()?;
    if let Some(parent) = path.parent().filter(|parent| !parent.as_os_str().is_empty()) {
        if let Ok(dir) = File::open(parent) {
            let _ = dir.sync_all();
        }
    }
    // The settings file is on a disk image. Flushing that file does not
    // flush the image itself onto the card.
    #[cfg(unix)]
    {
        let _ = std::process::Command::new("sync").status();
    }
    Ok(())
}

fn current_host() -> Host {
    if cfg!(windows) {
        Host::Windows
    } else if cfg!(target_os = "macos") {
        Host::Mac
    } else {
        Host::Other
    }
}

fn home_dir() -> Option<PathBuf> {
    let name = if cfg!(windows) { "USERPROFILE" } else { "HOME" };
    std::env::var_os(name).map(PathBuf::from)
}

fn config_dir(
    host: Host,
    xdg_config_home: Option<&str>,
    app_data: Option<&str>,
    home: Option<&Path>,
) -> PathBuf {
    if let Some(xdg) = xdg_config_home
        .map(str::trim)
        .filter(|path| !path.is_empty())
    {
        return PathBuf::from(xdg);
    }
    match host {
        Host::Windows => {
            if let Some(app_data) = app_data.map(str::trim).filter(|path| !path.is_empty()) {
                return PathBuf::from(app_data);
            }
            home.map_or_else(
                || PathBuf::from("."),
                |path| path.join("AppData").join("Roaming"),
            )
        }
        Host::Mac => home.map_or_else(
            || PathBuf::from("."),
            |path| path.join("Library").join("Application Support"),
        ),
        Host::Other => home.map_or_else(|| PathBuf::from("."), |path| path.join(".config")),
    }
}

impl From<io::Error> for SettingsError {
    fn from(error: io::Error) -> Self {
        Self::Io(error)
    }
}

#[cfg(test)]
mod tests {
    use std::fs;
    use std::path::PathBuf;
    use std::sync::atomic::{AtomicU64, Ordering};

    use super::{config_dir, BluetoothSpeaker, Host, Settings, SettingsError};

    fn scratch() -> PathBuf {
        static N: AtomicU64 = AtomicU64::new(0);
        let n = N.fetch_add(1, Ordering::Relaxed);
        std::env::temp_dir().join(format!("djusb-settings-{}-{n}.json", std::process::id()))
    }

    #[test]
    fn the_contract_object_round_trips() {
        let text = r#"{
  "customPlaylistOrders": {
    "rekordbox-857074f2fb38/2": ["7", "8", "1"]
  },
  "energyFlowOpen": false
}
"#;
        let settings = Settings::from_json(text).unwrap();
        assert_eq!(
            settings.order("rekordbox-857074f2fb38/2"),
            Some(["7".to_string(), "8".to_string(), "1".to_string()].as_slice())
        );
        assert!(!settings.energy_flow_open());
        let again = Settings::from_json(&settings.to_json()).unwrap();
        assert_eq!(again, settings);
    }

    #[test]
    fn only_true_opens_the_energy_flow_chart() {
        let open = Settings::from_json(r#"{"energyFlowOpen": true}"#).unwrap();
        assert!(open.energy_flow_open());
        for text in [
            r#"{}"#,
            r#"{"energyFlowOpen": false}"#,
            r#"{"energyFlowOpen": "true"}"#,
            r#"{"energyFlowOpen": 1}"#,
            r#"{"energyFlowOpen": null}"#,
        ] {
            assert!(
                !Settings::from_json(text).unwrap().energy_flow_open(),
                "{text}"
            );
        }
    }

    #[test]
    fn a_missing_or_unusable_order_map_means_there_are_no_orders() {
        for text in [
            r#"{}"#,
            r#"{"customPlaylistOrders": null}"#,
            r#"{"customPlaylistOrders": ["7"]}"#,
            r#"{"customPlaylistOrders": "rekordbox-1/2"}"#,
        ] {
            assert!(
                Settings::from_json(text).unwrap().orders().is_empty(),
                "{text}"
            );
        }
    }

    #[test]
    fn an_order_that_is_not_an_array_of_strings_is_ignored() {
        let settings = Settings::from_json(
            r#"{
                "customPlaylistOrders": {
                    "lib/bad": ["7", 8],
                    "lib/empty": [],
                    "lib/kept": ["3", "3", "1"],
                    "lib/number": 4,
                    "lib/nested": ["1", ["2"]]
                }
            }"#,
        )
        .unwrap();
        assert_eq!(settings.orders().len(), 2);
        assert_eq!(
            settings.order("lib/kept"),
            Some(["3".to_string(), "3".to_string(), "1".to_string()].as_slice())
        );
        assert_eq!(settings.order("lib/empty"), Some([].as_slice()));
    }

    #[test]
    fn unknown_fields_are_kept() {
        let mut settings = Settings::from_json(
            r#"{"speaker": "kitchen", "energyFlowOpen": true, "customPlaylistOrders": {}, "name": "wall"}"#,
        )
        .unwrap();
        settings.set_energy_flow_open(false);
        let text = settings.to_json();
        assert!(text.contains("\"speaker\": \"kitchen\""), "{text}");
        assert!(text.contains("\"name\": \"wall\""), "{text}");
        let again = Settings::from_json(&text).unwrap();
        assert_eq!(again.to_json(), text);
    }

    #[test]
    fn the_volume_limit_is_a_level_from_zero_to_one() {
        assert_eq!(Settings::new().volume_limit(), 1.0);
        assert_eq!(Settings::from_json("{}").unwrap().volume_limit(), 1.0);
        let limited = Settings::from_json(r#"{"volumeLimit": 0.4}"#).unwrap();
        assert!((limited.volume_limit() - 0.4).abs() < 0.001);
        assert_eq!(
            Settings::from_json(r#"{"volumeLimit": 4}"#)
                .unwrap()
                .volume_limit(),
            1.0
        );
        assert_eq!(
            Settings::from_json(r#"{"volumeLimit": -1}"#)
                .unwrap()
                .volume_limit(),
            0.0
        );
        assert_eq!(
            Settings::from_json(r#"{"volumeLimit": "loud"}"#)
                .unwrap()
                .volume_limit(),
            1.0
        );

        let mut settings = Settings::new();
        settings.set_volume_limit(0.4);
        let again = Settings::from_json(&settings.to_json()).unwrap();
        assert!((again.volume_limit() - 0.4).abs() < 0.001);
        assert!(
            again.to_json().contains("volumeLimit"),
            "{}",
            again.to_json()
        );
        settings.set_volume_limit(1.0);
        assert!(!settings.to_json().contains("volumeLimit"));
        settings.set_volume_limit(f32::NAN);
        assert_eq!(settings.volume_limit(), 1.0);
    }

    #[test]
    fn the_display_colour_is_green_until_one_is_chosen() {
        assert_eq!(Settings::new().display_color(), "green");
        assert!(!Settings::new().to_json().contains("displayColor"));
        assert_eq!(
            Settings::from_json(r#"{"displayColor": "scan"}"#)
                .unwrap()
                .display_color(),
            "scan"
        );
        assert_eq!(
            Settings::from_json(r#"{"displayColor": ""}"#)
                .unwrap()
                .display_color(),
            "green"
        );
        assert_eq!(
            Settings::from_json(r#"{"displayColor": 3}"#)
                .unwrap()
                .display_color(),
            "green"
        );
        let mut settings = Settings::new();
        settings.set_display_color("aqua");
        let again = Settings::from_json(&settings.to_json()).unwrap();
        assert_eq!(again.display_color(), "aqua");
        assert!(again.to_json().contains("displayColor"));
        settings.set_display_color("");
        assert_eq!(settings.display_color(), "green");
        assert!(!settings.to_json().contains("displayColor"));
    }

    #[test]
    fn the_bluetooth_speaker_is_kept_and_left_out_until_one_is_chosen() {
        assert!(Settings::new().bluetooth_speaker().is_none());
        assert!(!Settings::new().to_json().contains("bluetoothSpeaker"));
        assert!(Settings::from_json("{}")
            .unwrap()
            .bluetooth_speaker()
            .is_none());
        assert!(Settings::from_json(r#"{"bluetoothSpeaker": "Booth"}"#)
            .unwrap()
            .bluetooth_speaker()
            .is_none());
        assert!(Settings::from_json(
            r#"{"bluetoothSpeaker": {"address": "nope", "name": "Booth"}}"#
        )
        .unwrap()
        .bluetooth_speaker()
        .is_none());

        let saved = Settings::from_json(
            r#"{"bluetoothSpeaker": {"address": "aa-bb-cc-dd-ee-ff", "name": " Booth "}}"#,
        )
        .unwrap();
        let speaker = saved.bluetooth_speaker().unwrap();
        assert_eq!(speaker.address(), "AA:BB:CC:DD:EE:FF");
        assert_eq!(speaker.name(), "Booth");

        let mut settings = Settings::new();
        settings.set_bluetooth_speaker(BluetoothSpeaker::new("AA:BB:CC:DD:EE:FF", "Booth"));
        let again = Settings::from_json(&settings.to_json()).unwrap();
        assert_eq!(
            again.bluetooth_speaker().map(BluetoothSpeaker::address),
            Some("AA:BB:CC:DD:EE:FF")
        );
        assert!(
            again.to_json().contains("bluetoothSpeaker"),
            "{}",
            again.to_json()
        );
        settings.set_bluetooth_speaker(None);
        assert!(settings.bluetooth_speaker().is_none());
        assert!(!settings.to_json().contains("bluetoothSpeaker"));
        assert!(BluetoothSpeaker::new("AA:BB:CC:DD:EE", "Booth").is_none());
        assert_eq!(
            BluetoothSpeaker::new("AA:BB:CC:DD:EE:FF", "  ")
                .unwrap()
                .name(),
            "AA:BB:CC:DD:EE:FF"
        );
    }

    #[test]
    fn a_file_that_is_not_an_object_is_left_unread() {
        let error = Settings::from_json("[1, 2]").unwrap_err();
        assert!(matches!(error, SettingsError::Format(_)));
        assert!(!Settings::from_json("").unwrap_err().to_string().is_empty());
    }

    #[test]
    fn saving_creates_the_file_and_replaces_it() {
        let path = scratch();
        let _ = fs::remove_file(&path);
        let mut settings = Settings::new();
        settings.set_order("rekordbox-1/2", vec!["8".to_string(), "1".to_string()]);
        settings.set_energy_flow_open(true);
        settings.save(&path).unwrap();
        let mut loaded = Settings::load(&path).unwrap();
        assert_eq!(
            loaded.order("rekordbox-1/2"),
            Some(["8".to_string(), "1".to_string()].as_slice())
        );
        assert!(loaded.energy_flow_open());

        loaded.reset_order("rekordbox-1/2");
        loaded.save(&path).unwrap();
        let cleared = Settings::load(&path).unwrap();
        assert!(cleared.order("rekordbox-1/2").is_none());
        let _ = fs::remove_file(&path);
    }

    #[test]
    fn a_missing_file_is_the_default() {
        let path = scratch();
        let _ = fs::remove_file(&path);
        let settings = Settings::load(&path).unwrap();
        assert!(settings.orders().is_empty());
        assert!(!settings.energy_flow_open());
    }

    #[test]
    fn save_creates_missing_directories() {
        let path = scratch();
        let nested = path
            .with_extension("dir")
            .join("djusb")
            .join("settings.json");
        let _ = fs::remove_dir_all(path.with_extension("dir"));
        Settings::new().save(&nested).unwrap();
        assert!(nested.is_file());
        let _ = fs::remove_dir_all(path.with_extension("dir"));
    }

    #[test]
    fn the_config_directory_follows_the_host() {
        let home = PathBuf::from("/home/dj");
        assert_eq!(
            config_dir(Host::Other, None, None, Some(&home)),
            PathBuf::from("/home/dj/.config")
        );
        assert_eq!(
            config_dir(Host::Other, Some("/var/config"), None, Some(&home)),
            PathBuf::from("/var/config")
        );
        assert_eq!(
            config_dir(Host::Other, Some("  "), None, Some(&home)),
            PathBuf::from("/home/dj/.config")
        );
        assert_eq!(
            config_dir(Host::Mac, None, None, Some(&home)),
            home.join("Library").join("Application Support")
        );
        assert_eq!(
            config_dir(
                Host::Windows,
                None,
                Some(r"C:\Users\dj\AppData\Roaming"),
                Some(&home)
            ),
            PathBuf::from(r"C:\Users\dj\AppData\Roaming")
        );
        assert_eq!(
            config_dir(Host::Windows, None, None, Some(&home)),
            home.join("AppData").join("Roaming")
        );
        assert_eq!(
            config_dir(
                Host::Windows,
                Some("/xdg"),
                Some(r"C:\AppData"),
                Some(&home)
            ),
            PathBuf::from("/xdg")
        );
    }
}
