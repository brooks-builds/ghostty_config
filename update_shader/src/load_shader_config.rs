use std::{
    fmt::Display,
    fs::read_to_string,
    path::{Path, PathBuf},
};

use eyre::{Context, ContextCompat, Result};

#[derive(Debug)]
pub struct ShaderConfigLine {
    pub active: bool,
    pub shader_path: String,
}

impl ShaderConfigLine {
    pub fn toggle(&mut self) -> bool {
        self.active = !self.active;
        self.active
    }

    pub fn activate(&mut self) {
        self.active = true;
    }

    pub fn deactivate(&mut self) {
        self.active = false;
    }

    pub fn name(&self) -> Result<String> {
        let path = PathBuf::from(&self.shader_path);
        let name = path
            .file_name()
            .context("extracting file name from config line")?;
        let name = name.to_string_lossy();
        let name = name
            .strip_suffix(".glsl")
            .context("stripping .glsl from name")?;

        Ok(name.to_string())
    }
}

impl Display for ShaderConfigLine {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        let mut active = String::new();
        if !self.active {
            active.push_str("# ");
        }

        write!(f, "{active}custom-shader = {}", self.shader_path)
    }
}

pub fn load_shader_config(path: &Path) -> Result<Vec<ShaderConfigLine>> {
    let ghostty_shader_config =
        read_to_string(path).context("Reading ghostty shader config file to string")?;
    let mut lines = vec![];

    for line in ghostty_shader_config.lines() {
        let disabled = line.starts_with("#");
        let shader_path = line
            .split("=")
            .last()
            .context("getting path")?
            .trim()
            .to_owned();

        if shader_path.is_empty() {
            continue;
        }

        lines.push(ShaderConfigLine {
            active: !disabled,
            shader_path,
        });
    }

    Ok(lines)
}
