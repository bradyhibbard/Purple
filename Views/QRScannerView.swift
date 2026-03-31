//
//  QRScannerView.swift
//  Postr
//
//  Created by Brady Hibbard on 9/18/25.
//

import SwiftUI
import AVFoundation

struct QRScannerView: UIViewControllerRepresentable {
    @Environment(\.presentationMode) var presentationMode
    var viewModel: AppViewModel

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIViewController(context: Context) -> ScannerViewController {
        let controller = ScannerViewController()
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ uiViewController: ScannerViewController, context: Context) {}

    class Coordinator: NSObject, ScannerViewControllerDelegate {
        let parent: QRScannerView

        init(parent: QRScannerView) {
            self.parent = parent
        }

        @MainActor func didFindQRCode(_ code: String) {
            parent.viewModel.updateIPAddress(from: code)
            parent.presentationMode.wrappedValue.dismiss()
        }
    }
}

