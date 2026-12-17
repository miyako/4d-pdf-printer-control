use std::fmt::Write as _;
use std::path::Path;

#[cfg(windows)]
mod windows_printer;

const VERSION: &str = env!("CARGO_PKG_VERSION");

fn quote(value: &str) -> String {
    let mut result = String::from("\"");
    for character in value.chars() {
        match character {
            '"' => result.push_str("\\\""),
            '\\' => result.push_str("\\\\"),
            '\u{08}' => result.push_str("\\b"),
            '\u{0c}' => result.push_str("\\f"),
            '\n' => result.push_str("\\n"),
            '\r' => result.push_str("\\r"),
            '\t' => result.push_str("\\t"),
            character if character < '\u{20}' => {
                write!(result, "\\u{:04x}", character as u32).unwrap();
            }
            character => result.push(character),
        }
    }
    result.push('"');
    result
}

fn error(code: &str, message: &str) -> i32 {
    eprintln!(
        "{{\"protocol\":1,\"error\":{{\"code\":{},\"message\":{}}}}}",
        quote(code),
        quote(message)
    );
    2
}

fn valid_destination(destination: &str) -> bool {
    let path = Path::new(destination);
    path.is_absolute()
        && path
            .extension()
            .is_some_and(|ext| ext.eq_ignore_ascii_case("pdf"))
}

fn valid_id(id: &str) -> bool {
    id.len() == 32
        && id
            .bytes()
            .all(|c| c.is_ascii_digit() || (b'a'..=b'f').contains(&c))
}

fn run(args: &[String]) -> i32 {
    if args == ["--version"] {
        println!("{{\"protocol\":1,\"version\":{}}}", quote(VERSION));
        return 0;
    }
    if args == ["capabilities"] {
        println!(r#"{{"protocol":1,"feature":"pdf-printer-control"}}"#);
        return 0;
    }
    if let [command, destination] = args {
        if command == "inspect-argument" {
            println!("{{\"protocol\":1,\"argument\":{}}}", quote(destination));
            return 0;
        }
        if command == "validate-id" {
            if !valid_id(destination) {
                return error(
                    "invalid_id",
                    &format!("invalid registration id: {destination}"),
                );
            }
            println!("{{\"protocol\":1,\"id\":{}}}", quote(destination));
            return 0;
        }
        if command == "validate-destination" {
            if !valid_destination(destination) {
                return error(
                    "invalid_destination",
                    &format!("destination must be an absolute PDF path: {destination}"),
                );
            }
            println!("{{\"protocol\":1,\"destination\":{}}}", quote(destination));
            return 0;
        }
        if command == "register" && !valid_destination(destination) {
            return error(
                "invalid_destination",
                &format!("destination must be an absolute PDF path: {destination}"),
            );
        }
        if matches!(command.as_str(), "submitted" | "status" | "cancel") && !valid_id(destination) {
            return error(
                "invalid_id",
                &format!("invalid registration id: {destination}"),
            );
        }
        if matches!(
            command.as_str(),
            "register" | "submitted" | "status" | "cancel"
        ) {
            return forward(command, destination);
        }
    }
    error(
        "invalid_arguments",
        "expected --version, capabilities, or inspect-argument/validate-id/validate-destination/register/submitted/status/cancel with one operand",
    )
}

#[cfg(windows)]
fn forward(command: &str, operand: &str) -> i32 {
    use std::io::Write;
    use std::os::windows::process::CommandExt;
    use std::process::Command;

    let client = match windows_printer::client_path(command == "register") {
        Ok(path) => path,
        Err(message) => return error("printer_unavailable", &message),
    };
    match Command::new(&client)
        .args([command, operand])
        .creation_flags(0x08000000)
        .output()
    {
        Ok(output) => {
            if let Err(e) = std::io::stdout().write_all(&output.stdout) {
                return error("output_error", &format!("writing stdout failed: {e}"));
            }
            if let Err(e) = std::io::stderr().write_all(&output.stderr) {
                return error("output_error", &format!("writing stderr failed: {e}"));
            }
            output.status.code().unwrap_or_else(|| {
                error(
                    "indeterminate",
                    "generic-pdf terminated without an exit status",
                )
            })
        }
        Err(e) => error(
            "launch_failed",
            &format!("cannot start generic-pdf.exe: {e}"),
        ),
    }
}

#[cfg(not(windows))]
fn forward(_: &str, _: &str) -> i32 {
    error(
        "unsupported_platform",
        "generic-pdf is available only on Windows",
    )
}

fn main() {
    let args: Result<Vec<String>, _> = std::env::args_os()
        .skip(1)
        .map(|arg| arg.into_string())
        .collect();
    let status = match args {
        Ok(args) => run(&args),
        Err(_) => error("invalid_arguments", "arguments must be valid UTF-8"),
    };
    std::process::exit(status);
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn destination_must_be_absolute_and_pdf() {
        let destination = std::env::temp_dir().join("quoted \" output.PDF");
        assert!(valid_destination(destination.to_str().unwrap()));
        assert!(!valid_destination("relative.pdf"));
        assert!(!valid_destination(
            std::env::temp_dir().join("output.txt").to_str().unwrap()
        ));
    }

    #[test]
    fn strings_are_json_escaped() {
        assert_eq!(quote("a\"\\\n\u{0001}"), "\"a\\\"\\\\\\n\\u0001\"");
    }

    #[test]
    fn registration_ids_have_exact_lowercase_hex_shape() {
        assert!(valid_id("0123456789abcdef0123456789abcdef"));
        assert!(!valid_id("0123456789abcdef0123456789abcdeF"));
        assert!(!valid_id("0123456789abcdef0123456789abcde"));
        assert!(!valid_id("0123456789abcdef0123456789abcdeg"));
    }
}
