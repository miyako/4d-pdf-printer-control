use std::ffi::OsStr;
use std::os::windows::ffi::OsStrExt;
use std::path::PathBuf;
use std::ptr;

const FAMILY: &str = "FourDJapan.GenericPrintToPDF_rjbf83hq3ysng";
const NAME: &str = "FourDJapan.GenericPrintToPDF";
const VERSION: &str = "0.2.7.0";
const PRINTER: &str = "Generic Print to PDF (Silent)";
const INSUFFICIENT_BUFFER: i32 = 122;

#[link(name = "kernel32")]
extern "system" {
    fn GetPackagesByPackageFamily(
        family: *const u16,
        count: *mut u32,
        names: *mut *mut u16,
        length: *mut u32,
        buffer: *mut u16,
    ) -> i32;
}

#[repr(C)]
struct Guid {
    data1: u32,
    data2: u16,
    data3: u16,
    data4: [u8; 8],
}

#[link(name = "shell32")]
extern "system" {
    fn SHGetKnownFolderPath(
        id: *const Guid,
        flags: u32,
        token: *mut u8,
        path: *mut *mut u16,
    ) -> i32;
}

#[link(name = "ole32")]
extern "system" {
    fn CoTaskMemFree(memory: *mut u8);
}

#[repr(C)]
struct PrinterInfo5 {
    name: *const u16,
    port: *const u16,
    attributes: u32,
    device_not_selected_timeout: u32,
    transmission_retry_timeout: u32,
}

#[link(name = "winspool")]
extern "system" {
    fn EnumPrintersW(
        flags: u32,
        name: *const u16,
        level: u32,
        buffer: *mut u8,
        size: u32,
        needed: *mut u32,
        count: *mut u32,
    ) -> i32;
}

fn wide(value: &str) -> Vec<u16> {
    OsStr::new(value).encode_wide().chain(Some(0)).collect()
}

unsafe fn read_wide(value: *const u16) -> Result<String, String> {
    if value.is_null() {
        return Err("Windows returned an empty printer or package name".into());
    }
    let mut length = 0;
    while *value.add(length) != 0 {
        length += 1;
    }
    String::from_utf16(std::slice::from_raw_parts(value, length))
        .map_err(|_| "Windows returned invalid UTF-16".into())
}

fn supported_package(full_name: &str) -> bool {
    let fields: Vec<_> = full_name.split('_').collect();
    fields.len() == 5
        && fields[0] == NAME
        && fields[1] == VERSION
        && matches!(fields[2], "x64" | "arm64")
        && fields[3].is_empty()
        && fields[4] == "rjbf83hq3ysng"
}

fn check_package() -> Result<(), String> {
    let family = wide(FAMILY);
    let mut count = 0;
    let mut length = 0;
    let status = unsafe {
        GetPackagesByPackageFamily(
            family.as_ptr(),
            &mut count,
            ptr::null_mut(),
            &mut length,
            ptr::null_mut(),
        )
    };
    if status == 0 && count == 0 {
        return Err(format!("printer package {FAMILY} is not registered"));
    }
    if status != INSUFFICIENT_BUFFER {
        return Err(format!(
            "cannot enumerate printer package {FAMILY}: Windows error {status}"
        ));
    }
    let mut names = vec![ptr::null_mut(); count as usize];
    let mut buffer = vec![0u16; length as usize];
    let status = unsafe {
        GetPackagesByPackageFamily(
            family.as_ptr(),
            &mut count,
            names.as_mut_ptr(),
            &mut length,
            buffer.as_mut_ptr(),
        )
    };
    if status != 0 {
        return Err(format!(
            "cannot read printer package {FAMILY}: Windows error {status}"
        ));
    }
    let mut packages = Vec::new();
    for &name in names.iter().take(count as usize) {
        packages.push(unsafe { read_wide(name)? });
    }
    if packages.len() != 1 || !supported_package(&packages[0]) {
        return Err(format!(
            "expected one supported {FAMILY} {VERSION} package; found {packages:?}"
        ));
    }
    Ok(())
}

fn check_queue() -> Result<(), String> {
    const LOCAL: u32 = 2;
    let mut needed = 0;
    let mut count = 0;
    let status = unsafe {
        EnumPrintersW(
            LOCAL,
            ptr::null(),
            5,
            ptr::null_mut(),
            0,
            &mut needed,
            &mut count,
        )
    };
    if status == 0 && std::io::Error::last_os_error().raw_os_error() != Some(INSUFFICIENT_BUFFER) {
        return Err(format!(
            "cannot enumerate local printers: {}",
            std::io::Error::last_os_error()
        ));
    }
    if needed == 0 {
        return Err("no local printers were found".into());
    }
    // The returned buffer contains pointers and must have pointer alignment.
    let words = (needed as usize + std::mem::size_of::<usize>() - 1) / std::mem::size_of::<usize>();
    let mut buffer = vec![0usize; words];
    let status = unsafe {
        EnumPrintersW(
            LOCAL,
            ptr::null(),
            5,
            buffer.as_mut_ptr().cast(),
            needed,
            &mut needed,
            &mut count,
        )
    };
    if status == 0 {
        return Err(format!(
            "cannot read local printers: {}",
            std::io::Error::last_os_error()
        ));
    }
    let printers = unsafe {
        std::slice::from_raw_parts(buffer.as_ptr().cast::<PrinterInfo5>(), count as usize)
    };
    let mut queues = Vec::new();
    for printer in printers {
        let name = unsafe { read_wide(printer.name)? };
        let port = unsafe { read_wide(printer.port)? };
        queues.push((name, port));
    }
    validate_queue(&queues)
}

fn validate_queue(queues: &[(String, String)]) -> Result<(), String> {
    let prefix = format!("{FAMILY}_desktop-pdf:silent_").to_ascii_lowercase();
    let matching_ports = queues
        .iter()
        .filter(|(_, port)| port.to_ascii_lowercase().starts_with(&prefix))
        .collect::<Vec<_>>();
    let matching_names = matching_ports
        .iter()
        .filter(|(name, _)| name == PRINTER)
        .count();
    if matching_ports.len() != 1 || matching_names != 1 {
        return Err(format!(
            "expected exactly one {PRINTER} queue associated with {FAMILY}; found {} associated queues and {matching_names} with the required name",
            matching_ports.len()
        ));
    }
    Ok(())
}

pub fn client_path(require_queue: bool) -> Result<PathBuf, String> {
    check_package()?;
    if require_queue {
        check_queue()?;
    }
    let local_app_data = Guid {
        data1: 0xf1b32785,
        data2: 0x6fba,
        data3: 0x4fcf,
        data4: [0x9d, 0x55, 0x7b, 0x8e, 0x7f, 0x15, 0x70, 0x91],
    };
    let mut local = ptr::null_mut();
    let result = unsafe { SHGetKnownFolderPath(&local_app_data, 0, ptr::null_mut(), &mut local) };
    if result < 0 {
        return Err(format!("cannot resolve LocalAppData: HRESULT {result:#x}"));
    }
    let local_path = unsafe { read_wide(local) };
    unsafe { CoTaskMemFree(local.cast()) };
    let local = local_path?;
    let path = PathBuf::from(local)
        .join("Microsoft")
        .join("WindowsApps")
        .join(FAMILY)
        .join("generic-pdf.exe");
    if !path.is_file() {
        return Err(format!(
            "package-specific printer client is missing: {}",
            path.display()
        ));
    }
    Ok(path)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn supported_package_identity_is_exact() {
        assert!(supported_package(
            "FourDJapan.GenericPrintToPDF_0.2.7.0_x64__rjbf83hq3ysng"
        ));
        assert!(supported_package(
            "FourDJapan.GenericPrintToPDF_0.2.7.0_arm64__rjbf83hq3ysng"
        ));
        assert!(!supported_package(
            "FourDJapan.GenericPrintToPDF_0.2.8.0_x64__rjbf83hq3ysng"
        ));
        assert!(!supported_package(
            "FourDJapan.GenericPrintToPDF_0.2.7.0_x64__other"
        ));
        assert!(!supported_package(
            "FourDJapan.GenericPrintToPDF_0.2.7.0_x64_resources_rjbf83hq3ysng"
        ));
    }

    #[test]
    fn silent_queue_must_be_unique_and_bound_to_package() {
        let queue = (
            PRINTER.to_string(),
            format!("{FAMILY}_desktop-pdf:silent_S-1"),
        );
        assert!(validate_queue(std::slice::from_ref(&queue)).is_ok());
        assert!(validate_queue(&[]).is_err());
        assert!(validate_queue(&[queue.clone(), queue]).is_err());
        assert!(validate_queue(&[(PRINTER.into(), "other-port".into())]).is_err());
        assert!(
            validate_queue(&[("renamed".into(), format!("{FAMILY}_desktop-pdf:silent_S-1"))])
                .is_err()
        );
    }

    #[test]
    #[ignore = "requires the installed printer package and queue; performs read-only discovery"]
    fn installed_printer_is_discovered() {
        client_path(true).unwrap();
    }
}
