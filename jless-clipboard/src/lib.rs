//! The part of the `clipboard` crate that jless uses, without a desktop.
//!
//! The original needs an X11 display, which a container does not have. This
//! one asks the terminal to copy (the OSC 52 escape sequence), so `yy` reaches
//! your own clipboard through tmux, docker and ssh.
use std::error::Error;
use std::fs::OpenOptions;
use std::io::Write;

pub trait ClipboardProvider: Sized {
    fn new() -> Result<Self, Box<dyn Error>>;
    fn get_contents(&mut self) -> Result<String, Box<dyn Error>>;
    fn set_contents(&mut self, text: String) -> Result<(), Box<dyn Error>>;
}

pub struct ClipboardContext;

impl ClipboardProvider for ClipboardContext {
    fn new() -> Result<Self, Box<dyn Error>> {
        Ok(ClipboardContext)
    }

    fn get_contents(&mut self) -> Result<String, Box<dyn Error>> {
        Err("reading the clipboard is not supported".into())
    }

    fn set_contents(&mut self, text: String) -> Result<(), Box<dyn Error>> {
        let mut tty = OpenOptions::new().write(true).open("/dev/tty")?;
        write!(tty, "\x1b]52;c;{}\x07", base64(text.as_bytes()))?;
        Ok(tty.flush()?)
    }
}

fn base64(bytes: &[u8]) -> String {
    const DIGITS: &[u8; 64] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
    let mut out = String::new();
    for chunk in bytes.chunks(3) {
        let group = chunk
            .iter()
            .fold(0u32, |acc, byte| acc << 8 | u32::from(*byte))
            << (8 * (3 - chunk.len()));
        for i in 0..4 {
            if i <= chunk.len() {
                out.push(DIGITS[(group >> (18 - 6 * i) & 63) as usize] as char);
            } else {
                out.push('=');
            }
        }
    }
    out
}
