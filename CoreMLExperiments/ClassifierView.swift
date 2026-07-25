//
//  ClassifierView.swift
//  CoreMLExperiments
//
//  Created by Umashri Ramanathan on 25/07/26.
//

import SwiftUI

struct ClassifierView: View {
    @StateObject private var classifier = CameraClassifier()

    var body: some View {
        ZStack(alignment: .bottom) {
            CameraPreview(session: classifier.session)
                .ignoresSafeArea()

            VStack(spacing: 4) {
                Text(classifier.label.capitalized)
                    .font(.title2).bold()
                Text("\(Int(classifier.confidence * 100))% confidence")
                    .font(.subheadline)
            }
            .padding()
            .frame(maxWidth: .infinity)
            .background(.ultraThinMaterial)
        }
        .onAppear { classifier.start() }
        .onDisappear { classifier.stop() }
    }
}

#Preview {
    ClassifierView()
}
