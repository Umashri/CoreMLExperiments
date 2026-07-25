//
//  AVCaptureVideoDataOutput.swift
//  CoreMLExperiments
//
//  Created by Umashri Ramanathan on 25/07/26.
//

import AVFoundation
import Vision
import CoreImage
import Combine

@MainActor
final class CameraClassifier: NSObject, ObservableObject {
    @Published var label: String = "Point at something"
    @Published var confidence: Double = 0

    nonisolated(unsafe) let session = AVCaptureSession()
    private let queue = DispatchQueue(label: "camera.frames")

    nonisolated(unsafe) private var request: VNCoreMLRequest?
    nonisolated(unsafe) private var isProcessing = false

    override init() {
        super.init()
        configureModel()
        configureSession()
    }
    
    private func configureSession() {
        session.beginConfiguration()
        session.sessionPreset = .high

        guard let device = AVCaptureDevice.default(for: .video),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else {
            session.commitConfiguration()
            return
        }
        session.addInput(input)

        let output = AVCaptureVideoDataOutput()
        output.setSampleBufferDelegate(self, queue: queue)
        if session.canAddOutput(output) { session.addOutput(output) }

        session.commitConfiguration()
        
    }
    
    nonisolated func start() {
        queue.async { [session] in session.startRunning() }
    }
    nonisolated func stop() {
        queue.async { [session] in session.stopRunning() }
    }

    nonisolated private func configureModel() {
        do {
            let config = MLModelConfiguration()
            let coreMLModel = try MobileNetV2(configuration: config).model
            let visionModel = try VNCoreMLModel(for: coreMLModel)
            let req = VNCoreMLRequest(model: visionModel) { [weak self] req, _ in
                guard let results = req.results as? [VNClassificationObservation],
                      let top = results.first else { return }
                Task { @MainActor in
                    self?.label = top.identifier
                    self?.confidence = Double(top.confidence)
                }
            }
            req.imageCropAndScaleOption = .centerCrop
            self.request = req
        } catch {
            print("Model setup failed:", error)
        }
    }
}

extension CameraClassifier: AVCaptureVideoDataOutputSampleBufferDelegate {
    nonisolated func captureOutput(_ output: AVCaptureOutput,
                                   didOutput sampleBuffer: CMSampleBuffer,
                                   from connection: AVCaptureConnection) {
        guard !isProcessing else { return }   // now runs synchronously on the camera queue
        isProcessing = true
        defer { isProcessing = false }

        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer),
              let request = request else { return }

        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .right)
        try? handler.perform([request])
    }
}
