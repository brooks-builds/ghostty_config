use clap::Parser;
use eyre::Result;
use std::{env, path::PathBuf, thread::sleep, time::Duration};
use update_shader::{
    announce::announce, config_reload::reload_ghostty_config, shader_config::ShaderConfig,
};

fn main() -> Result<()> {
    color_eyre::install()?;

    let home_path = env::home_dir().expect("Missing home directory");
    let ghostty_config = home_path.join(".config/ghostty/config_shaders");
    let args = Args::parse();
    let mut shader_config = ShaderConfig::load(&ghostty_config)?;
    let shader = args.shader.unwrap_or_else(|| {
        shader_config
            .get_random()
            .expect("cannot get random name for some reason")
    });

    if args.toggle {
        let new_state = shader_config.toggle_shader(&shader)?;

        shader_config.save()?;
        let message = if new_state {
            format!("Shader {} now active", shader)
        } else {
            format!("Shader {} disabled", shader)
        };

        reload_ghostty_config(&args.reload_script)?;
        announce(message)?;
    } else {
        let time_to_activate = Duration::from_mins(
            args.minutes
                .expect("getting minutes from args since we're not toggling"),
        );

        shader_config.activate(&shader)?;
        shader_config.save()?;
        reload_ghostty_config(&args.reload_script)?;
        announce(format!("{} activated", shader))?;

        sleep(time_to_activate);

        shader_config.deactivate(&shader)?;
        shader_config.save()?;
        reload_ghostty_config(&args.reload_script)?;
        announce(format!("{} no longer active", shader))?;
    }

    Ok(())
}

#[derive(Parser, Debug)]
#[command(version, about, long_about = None)]
struct Args {
    #[arg(short, long)]
    pub shader: Option<String>,
    #[arg(short, long)]
    pub reload_script: PathBuf,
    #[arg(short, long)]
    pub toggle: bool,
    #[arg(short, long)]
    pub minutes: Option<u64>,
}
