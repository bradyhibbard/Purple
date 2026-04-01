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
                Section(header: Text("Slideshow Settings"),
                        footer: Text("These settings are sent to your poster display the next time you sync.")) {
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

                // MARK: About — TMDB attribution required by API terms of service
                Section(header: Text("About")) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("This product uses the TMDB API but is not endorsed or certified by TMDB.")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                        Link("themoviedb.org", destination: URL(string: "https://www.themoviedb.org")!)
                            .font(.footnote)
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
