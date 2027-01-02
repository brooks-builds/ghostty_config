use std::{
    fs::OpenOptions,
    io::Write,
    path::{Path, PathBuf},
};

use eyre::{Context, ContextCompat, Result};

use crate::load_shader_config::{self, ShaderConfigLine};

#[derive(Debug)]
pub struct ShaderConfig {
    lines: Vec<ShaderConfigLine>,
    path: PathBuf,
}

impl ShaderConfig {
    pub fn load(path: &Path) -> Result<Self> {
        let lines = load_shader_config::load_shader_config(path)?;

        Ok(Self {
            lines,
            path: path.to_path_buf(),
        })
    }

    pub fn toggle_shader(&mut self, name: &str) -> Result<bool> {
        let config = self.find_by_name(name).context("finding config by name")?;
        Ok(config.toggle())
    }

    pub fn save(&self) -> Result<()> {
        let mut shader_config_handle = OpenOptions::new()
            .write(true)
            .truncate(true)
            .open(&self.path)
            .context("Opening shader config file for writing")?;

        for line in &self.lines {
            writeln!(shader_config_handle, "{line}")?;
        }

        Ok(())
    }

    pub fn activate(&mut self, name: &str) -> Result<()> {
        let config = self
            .find_by_name(name)
            .context("Finding config line to activate")?;
        config.activate();

        Ok(())
    }

    pub fn deactivate(&mut self, name: &str) -> Result<()> {
        let config = self
            .find_by_name(name)
            .context("Finding config line to deactivate")?;
        config.deactivate();

        Ok(())
    }

    pub fn get_random(&self) -> Result<String> {
        let index: usize = rand::random_range(0..self.lines.len());
        let random_config = &self.lines[index];
        random_config.name()
    }

    fn find_by_name(&mut self, name: &str) -> Option<&mut ShaderConfigLine> {
        self.lines
            .iter_mut()
            .find(|config| config.shader_path.contains(name))
    }
}
