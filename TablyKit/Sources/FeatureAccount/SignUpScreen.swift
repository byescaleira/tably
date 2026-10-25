import FeatureCore
import SwiftUI
import TablyDesignSystem

#if !os(tvOS)
    public struct SignUpScreen: View {
        @Environment(SignUpModel.self) private var model
        @Environment(\.close) private var close

        public init() {}

        public var body: some View {
            ScrollView {
                VStack(spacing: .spaceXL) {
                    GuidePage(verbatim: model.title, message: model.message) {
                        TablyAnimationView(.account)
                    } content: {
                        SignUpSteps()
                    }
                    SignUpActions()
                }
                .padding([.horizontal, .bottom], .spaceXL)
                .padding(.top, .spaceL)
            }
            .scrollBounceBehavior(.basedOnSize)
            .readableWidth()
            .background(.sheetBackground)
            .fontDesign(.rounded)
            .onOpenURL(prefersInApp: true)
            #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", systemImage: "xmark") { close() }
                        .tint(Color.primary)
                }
            }
        }
    }

    private struct SignUpSteps: View {
        @Environment(SignUpModel.self) private var model

        var body: some View {
            VStack(spacing: .spaceM) {
                GuideSteps([
                    GuideStep(
                        "safari", color: .retroTeal, verbatim: model.websiteStepTitle,
                        detail: model.websiteStepDetail),
                    GuideStep(
                        "envelope", color: .retroDenim, verbatim: model.emailStepTitle,
                        detail: model.emailStepDetail),
                    GuideStep(
                        "person.crop.circle", color: .retroOrange,
                        verbatim: model.signInStepTitle, detail: model.signInStepDetail),
                ])
                VStack(spacing: .spaceHairline) {
                    Text(model.termsNotice)
                        .font(.rowDetail)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                    if let url = model.termsURL {
                        Link(destination: url) {
                            Text(model.termsTitle)
                                .font(.rowDetail.weight(.semibold))
                                .frame(minHeight: .rowHeight)
                                .contentShape(.rect)
                        }
                    }
                }
            }
        }
    }

    private struct SignUpActions: View {
        @Environment(SignUpModel.self) private var model
        @Environment(TablyNavigation.self) private var navigation
        @Environment(\.openURL) private var openURL

        var body: some View {
            VStack(spacing: .spaceM) {
                Button(model.openTitle) {
                    if let url = model.signUpURL { openURL(url) }
                }
                .primaryButton()
                .keyboardShortcut(.defaultAction)
                .disabled(!model.canOpenSignUp)
                .accessibilityHint(model.openHint)
                Button {
                    navigation.present(.signIn)
                } label: {
                    Text(model.signInTitle)
                        .font(.buttonLabel)
                        .frame(maxWidth: .infinity, minHeight: .rowHeight)
                        .contentShape(.rect)
                }
                .buttonStyle(.borderless)
            }
        }
    }
#endif
