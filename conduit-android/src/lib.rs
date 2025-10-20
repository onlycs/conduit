#![cfg(target_os = "android")]

use eframe::{CreationContext, egui};

#[unsafe(no_mangle)]
fn android_main(app: winit::platform::android::activity::AndroidApp) {
    let options = eframe::NativeOptions {
        android_app: Some(app),
        ..Default::default()
    };
    eframe::run_native(
        "conduit",
        options,
        Box::new(|cc| Ok(Box::new(Conduit::new(cc)))),
    )
    .unwrap()
}

pub struct Conduit {}

impl Conduit {
    fn new(_cc: &CreationContext<'_>) -> Self {
        Self {}
    }
}

impl eframe::App for Conduit {
    fn update(&mut self, ctx: &egui::Context, _frame: &mut eframe::Frame) {
        // Reserve space for the status bar at the top
        egui::TopBottomPanel::top("status_bar_space").show(ctx, |ui| {
            ui.set_height(58.0);
        });

        egui::CentralPanel::default().show(ctx, |ui| {
            ui.heading("Hello from eframe on Android!");
            ui.label("This is a simple eframe application running on Android.");
        });
    }
}
