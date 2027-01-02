use std::process::Command;

use eyre::{Context, Result};

pub fn announce(message: String) -> Result<()> {
    Command::new("say")
        .arg(message)
        .output()
        .context("reading a message out loud")?;

    Ok(())
}
