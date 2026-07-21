import Testing
import Foundation
import TablyDomain
@testable import FeatureProfile

@Suite("ProfileReducer", .serialized)
struct ProfileReducerTests {

    // MARK: - Fixtures

    private static let selfUser = FakeUserService.selfUser
    private static let publicUser = FakeUserService.publicUser
    private static let updatedUser = FakeUserService.updatedUser

    private func makeError(_ message: String) -> NebulaError {
        NebulaError(code: .init(domain: "test", code: 1), kind: .unknown, message: message)
    }

    // MARK: - Intent actions

    @Test("loadSelf sets loading phase and clears the error")
    func loadSelfSetsLoading() {
        var state = ProfileState()
        state.error = makeError("old")
        ProfileReducer.reduce(&state, .loadSelf)
        #expect(state.phase == .loading)
        #expect(state.error == nil)
    }

    @Test("loadPublic sets loading phase and clears the error")
    func loadPublicSetsLoading() {
        var state = ProfileState()
        state.error = makeError("old")
        ProfileReducer.reduce(&state, .loadPublic(username: "other"))
        #expect(state.phase == .loading)
        #expect(state.error == nil)
    }

    // MARK: - Result actions

    @Test("loaded sets the user, isSelf flag, and loaded phase")
    func loadedSetsUser() {
        var state = ProfileState()
        ProfileReducer.reduce(&state, .loaded(Self.selfUser, isSelf: true))
        #expect(state.phase == .loaded)
        #expect(state.user?.username == "rafa")
        #expect(state.isSelf == true)
        #expect(state.error == nil)
    }

    @Test("loaded for a public profile sets isSelf false")
    func loadedPublicIsNotSelf() {
        var state = ProfileState()
        ProfileReducer.reduce(&state, .loaded(Self.publicUser, isSelf: false))
        #expect(state.user?.username == "other")
        #expect(state.isSelf == false)
    }

    // MARK: - Edit actions

    @Test("beginEdit populates the edit buffer from the loaded user")
    func beginEditPopulatesBuffer() {
        var state = ProfileState()
        ProfileReducer.reduce(&state, .loaded(Self.selfUser, isSelf: true))
        ProfileReducer.reduce(&state, .beginEdit)

        #expect(state.editBuffer.username == "rafa")
        #expect(state.editBuffer.email == "rafa@example.com")
        #expect(state.editBuffer.description == "self desc")
        #expect(state.editBuffer.notifications == true)
        #expect(state.editBuffer.password == nil)
    }

    @Test("beginEdit is a no-op when no user is loaded")
    func beginEditNoUser() {
        var state = ProfileState()
        ProfileReducer.reduce(&state, .beginEdit)
        #expect(state.editBuffer == UpdateUserBody())
    }

    @Test("editChanged updates the edit buffer")
    func editChangedUpdatesBuffer() {
        var state = ProfileState()
        let buffer = UpdateUserBody(description: "new", notifications: false)
        ProfileReducer.reduce(&state, .editChanged(buffer))
        #expect(state.editBuffer.description == "new")
        #expect(state.editBuffer.notifications == false)
    }

    @Test("save sets the saving phase and clears the error")
    func saveSetsSaving() {
        var state = ProfileState()
        state.error = makeError("old")
        ProfileReducer.reduce(&state, .save(username: "rafa"))
        #expect(state.phase == .saving)
        #expect(state.error == nil)
    }

    @Test("saved updates the user and returns to loaded")
    func savedUpdatesUser() {
        var state = ProfileState()
        ProfileReducer.reduce(&state, .loaded(Self.selfUser, isSelf: true))
        ProfileReducer.reduce(&state, .saved(Self.updatedUser))

        #expect(state.phase == .loaded)
        #expect(state.user?.description == "edited desc")
        #expect(state.user?.notifications == false)
        #expect(state.isSelf == true)
        #expect(state.error == nil)
    }

    // MARK: - Failure handling

    @Test("failed with no profile drops to .failed")
    func failedNoProfileDropsToFailed() {
        var state = ProfileState()
        state.phase = .loading
        let err = makeError("boom")
        ProfileReducer.reduce(&state, .failed(err))
        #expect(state.phase == .failed)
        #expect(state.error?.message == "boom")
    }

    @Test("failed with an existing profile keeps it visible and records the error")
    func failedKeepsProfile() {
        var state = ProfileState()
        ProfileReducer.reduce(&state, .loaded(Self.selfUser, isSelf: true))
        let err = makeError("save failed")
        ProfileReducer.reduce(&state, .failed(err))
        #expect(state.phase == .loaded) // profile stays
        #expect(state.user?.username == "rafa")
        #expect(state.error?.message == "save failed")
    }

    @Test("clearError clears the error only")
    func clearError() {
        var state = ProfileState()
        state.error = makeError("old")
        state.phase = .loaded
        ProfileReducer.reduce(&state, .clearError)
        #expect(state.error == nil)
        #expect(state.phase == .loaded) // phase unchanged
    }
}

@Suite("ProfileViewModel", .serialized)
struct ProfileViewModelTests {

    @Test("loadSelf dispatches currentUser and loads the self profile")
    func loadSelf() async {
        let fake = FakeUserService()
        fake.currentUserResult = FakeUserService.selfUser
        let vm = await ProfileViewModel(users: fake)
        await vm.loadSelf()
        let state = await vm.state
        #expect(state.phase == .loaded)
        #expect(state.user?.username == "rafa")
        #expect(state.isSelf == true)
    }

    @Test("loadPublic dispatches getUser with the username")
    func loadPublic() async {
        let fake = FakeUserService()
        fake.getUserResult = FakeUserService.publicUser
        let vm = await ProfileViewModel(users: fake)
        await vm.loadPublic(username: "other")
        let state = await vm.state
        #expect(state.phase == .loaded)
        #expect(state.user?.username == "other")
        #expect(state.isSelf == false)
        #expect(fake.getUserUsernames == ["other"])
    }

    @Test("save dispatches updateUser with the edit buffer and username")
    func save() async {
        let fake = FakeUserService()
        fake.currentUserResult = FakeUserService.selfUser
        fake.updateUserResult = FakeUserService.updatedUser
        let vm = await ProfileViewModel(users: fake)
        await vm.loadSelf()
        await MainActor.run {
            vm.beginEdit()
            vm.editChanged(UpdateUserBody(description: "edited desc", notifications: false))
        }
        await vm.save()

        let state = await vm.state
        #expect(state.phase == .loaded)
        #expect(state.user?.description == "edited desc")
        #expect(fake.updateUserCalls.count == 1)
        #expect(fake.updateUserCalls.first?.username == "rafa")
        #expect(fake.updateUserCalls.first?.body.description == "edited desc")
        #expect(fake.updateUserCalls.first?.body.notifications == false)
    }

    @Test("save is a no-op when no user is loaded")
    func saveNoUser() async {
        let fake = FakeUserService()
        let vm = await ProfileViewModel(users: fake)
        await vm.save()
        #expect(fake.updateUserCalls.isEmpty)
    }

    @Test("a failed load records the error and drops to .failed")
    func failedLoad() async {
        let fake = FakeUserService()
        fake.currentUserError = NebulaError(
            code: .init(domain: "test", code: 1), kind: .network, message: "boom"
        )
        let vm = await ProfileViewModel(users: fake)
        await vm.loadSelf()
        let state = await vm.state
        #expect(state.phase == .failed)
        #expect(state.error?.message == "boom")
        #expect(state.user == nil)
    }
}