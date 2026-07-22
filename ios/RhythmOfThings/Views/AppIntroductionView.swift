import SwiftUI

struct AppIntroductionView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                GlowBackground()
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 24) {
                        heroSection
                        Text(L10n.introHowItWorks.uppercased())
                            .font(.system(size: 10, weight: .semibold))
                            .tracking(2)
                            .foregroundStyle(AppTheme.cyan)
                        featureCard(
                            icon: "waveform.circle.fill",
                            color: AppTheme.cyan,
                            title: L10n.introFeatureCapture,
                            description: L10n.introFeatureCaptureDesc
                        )
                        featureCard(
                            icon: "slider.vertical.3",
                            color: AppTheme.fuchsia,
                            title: L10n.introFeatureMix,
                            description: L10n.introFeatureMixDesc
                        )
                        featureCard(
                            icon: "square.and.arrow.up",
                            color: .green,
                            title: L10n.introFeatureExport,
                            description: L10n.introFeatureExportDesc
                        )
                        Text(L10n.introGetStarted)
                            .font(.subheadline)
                            .foregroundStyle(.gray)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.top, 8)
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 16)
                }
            }
            .navigationTitle(L10n.introTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("OK") { dismiss() }
                }
            }
        }
    }

    private var heroSection: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(AppTheme.cyan.opacity(0.15))
                    .frame(width: 88, height: 88)
                    .blur(radius: 20)
                Image(systemName: "waveform.path")
                    .font(.system(size: 36))
                    .foregroundStyle(AppTheme.gradient)
            }
            GradientTitle(subtitle: L10n.introSubtitle, title: L10n.appName, centered: true)
            Text(L10n.introTagline)
                .font(.subheadline)
                .foregroundStyle(.gray)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        }
        .padding(.bottom, 8)
    }

    private func featureCard(icon: String, color: Color, title: String, description: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(color)
                .frame(width: 44, height: 44)
                .background(color.opacity(0.15))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                Text(description)
                    .font(.caption)
                    .foregroundStyle(.gray)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.card)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
    }
}
