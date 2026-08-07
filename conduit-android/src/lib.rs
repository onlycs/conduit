#[cfg(not(target_os = "android"))]
compile_error!("This crate is only intended to be used on Android");

mod jvm;
mod keystore;

#[unsafe(no_mangle)]
pub unsafe extern "system" fn JNI_OnLoad(
    vm: *mut jni::sys::JavaVM,
    _reserved: *mut std::ffi::c_void,
) -> jni::sys::jint {
    unsafe { jvm::init(vm) };
    jni::sys::JNI_VERSION_1_6
}
