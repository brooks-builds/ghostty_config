use eyre::{Context, Result};
use std::{path::Path, process::Command};

pub fn reload_ghostty_config(path: &Path) -> Result<()> {
    let _command = Command::new(path).output().context("running reload script");
    Ok(())
}
