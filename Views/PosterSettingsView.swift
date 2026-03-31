//
//  PosterSettingsview.swift
//  Postr
//
//  Created by Brady Hibbard on 9/18/25.
//

import SwiftUI

struct PosterSettingsView: View {
    @Environment(\.dismiss) var dismiss

    @AppStorage("slideshowEnabled") var slideshowEnabled: Bool = true
    @AppStorage("transitionStyle") var transitionStyle: String = "Fade"
    @AppStorage("slideInterval") var slideInterval: Int = 10
    @AppStorage("startOnBoot") var startOnBoot: Bool = true

    let transitionOptions = ["Fade", "Slide", "Instant"]

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Slideshow Settings")) {
                    Toggle("Enable Slideshow", isOn: $slideshowEnabled)

                    Picker("Transition Style", selection: $transitionStyle) {
                        ForEach(transitionOptions, id: \.self) {
                            Text($0)
                        }
                    }

                    Stepper(value: $slideInterval, in: 3...60) {
                        Text("Slide Interval: \(slideInterval) sec")
                    }
                }

                Section(header: Text("Startup")) {
                    Toggle("Start on Boot", isOn: $startOnBoot)
                }
            }
            .navigationTitle("Poster Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

