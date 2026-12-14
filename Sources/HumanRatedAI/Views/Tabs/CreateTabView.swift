// This is free software: you can redistribute and/or modify it
// under the terms of the GNU General Public License 3.0
// as published by the Free Software Foundation https://fsf.org

//
//  CreateTabView.swift
//  human-rated-ai
//
//  Created by Denis Bystruev on 10/27/24.
//

import SkipKit
import SwiftUI

struct CreateTabView: View {
    @EnvironmentObject var authManager: AuthManager
    @State private var aiSetting = AISetting(name: "")
    @State private var errorMessage = ""
    @State private var imageURLDebounceTask: Task<Void, Never>?
    @State private var imageURLString = ""
    @State private var isEditMode = false
    @State private var isOpenSource = false
    @State private var isPublic = false
    @State private var isSaving = false
    @State private var showErrorAlert = false
    @State private var showSuccessAlert = false
    @State private var urlUpdateCounter = 0  // Track URL changes
    
    // Media picker states
    @State private var isUploading = false
    @State private var selectedImage: UIImage?
    @State private var selectedMediaURL: URL?
    @State private var showMediaPicker = false
    @State private var pickerType: MediaPickerType = .library
    
    // Initialize with an existing AI bot for editing
    init(editBot: AISetting? = nil) {
        if let bot = editBot {
            _aiSetting = State(initialValue: bot)
            _isEditMode = State(initialValue: true)
            _isPublic = State(initialValue: bot.isPublic)
            _isOpenSource = State(initialValue: bot.isOpenSource)
            if let imageURL = bot.imageURL {
                _imageURLString = State(initialValue: imageURL.absoluteString)
            }
        }
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Basic Information").font(.subheadline)) {
                    TextField("Name", text: Binding(
                        get: { aiSetting.name },
                        set: { aiSetting.name = $0 }
                    ))
                    .font(.body)
                    ZStack(alignment: .topLeading) {
                        if aiSetting.desc?.isEmptyTrimmed != false {
                            Text("Description")
                                .font(.body)
#if os(Android)
                                .foregroundColor(Color.gray)
                                .opacity(0.67)
                                .padding(.leading, 12)
                                .padding(.top, 18)
#else
                                .foregroundColor(Color(.placeholderText))
                                .padding(.top, 8)
#endif
                        }
                        
                        TextEditor(text: Binding(
                            get: { aiSetting.desc ?? "" },
                            set: { aiSetting.desc = $0 }
                        ))
                        .font(.body)
                        .scrollContentBackground(.hidden)
                        .padding(.horizontal, -4)
                        .frame(height: 100)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Toggle("Make Public", isOn: $isPublic)
                            .font(.body)
                            .onChange(of: isPublic) { newValue in
                                aiSetting.isPublic = newValue
                                if newValue.isFalse {
                                    isOpenSource = false
                                }
                            }
                        Text("Everyone can use your bot")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.leading, 6)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Toggle("Open Source", isOn: $isOpenSource)
                            .font(.body)
                            .onChange(of: isOpenSource) { newValue in
                                aiSetting.isOpenSource = newValue
                                if newValue {
                                    isPublic = true
                                }
                            }
                        Text("Everyone can see and copy your bot settings")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.leading, 6)
                    }
                }
                
                Section(header: Text("AI Configuration").font(.subheadline)) {
                    TextField("Image Caption Instructions", text: Binding(
                        get: { aiSetting.caption ?? "" },
                        set: { aiSetting.caption = $0 }
                    ))
                    .font(.body)
                    TextField("Prefix Instructions", text: Binding(
                        get: { aiSetting.prefix ?? "" },
                        set: { aiSetting.prefix = $0 }
                    ))
                    .font(.body)
                    TextField("Suffix Instructions", text: Binding(
                        get: { aiSetting.suffix ?? "" },
                        set: { aiSetting.suffix = $0 }
                    ))
                    .font(.body)
                    TextField("Welcome Message", text: Binding(
                        get: { aiSetting.welcome ?? "" },
                        set: { aiSetting.welcome = $0 }
                    ))
                    .font(.body)
                }
                
                Section(header: Text("Image").font(.subheadline)) {
                    // Image preview (if selected)
                    if let selectedImage {
                        HStack {
                            Spacer()
                            Image(uiImage: selectedImage)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 150, height: 150)
                                .clipShape(Circle())
                            Spacer()
                        }
                        .padding(.vertical, 4)
                    } else if let imageURL = aiSetting.imageURL {
                        // Show existing image preview from URL if available
                        VStack {
                            HStack {
                                Spacer()
                                // Use ID modifier with counter to force refresh when URL changes
                                CachedImage(url: imageURL) { imageData in
                                    if let image = UIImage(data: imageData) {
                                        Image(uiImage: image)
                                            .resizable()
                                            .scaledToFill()
                                    }
                                } placeholder: {
                                    ProgressView()
                                        .frame(width: 150, height: 150)
                                }
                                .id("cachedImage-\(imageURL.absoluteString)-\(urlUpdateCounter)")
                                .frame(width: 150, height: 150)
                                .clipShape(Circle())
                                Spacer()
                            }
                            Text("Image URL: \(imageURL.absoluteString)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                        }
                    } else {
                        // Show placeholder image when no image is selected
                        HStack {
                            Spacer()
                            Image(systemName: "person.crop.circle.fill")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 150, height: 150)
                                .foregroundColor(.gray)
                            Spacer()
                        }
                        .padding(.vertical, 4)
                    }
                    
                    // Image selection buttons
                    HStack {
#if os(Android)
                        Spacer()
#endif
                        Button(action: {
                            pickerType = .library
                            showMediaPicker = true
                        }) {
                            HStack {
#if !os(Android)
                                Image(systemName: "photo")
#endif
                                Text("From Library")
                            }
                        }
                        .buttonStyle(.bordered)
#if os(Android)
                        Spacer()
#endif
                        Button(action: {
                            pickerType = .camera
                            showMediaPicker = true
                        }) {
                            HStack {
#if !os(Android)
                                Image(systemName: "camera")
#endif
                                Text("Take Photo")
                            }
                        }
                        .buttonStyle(.bordered)
#if os(Android)
                        Spacer()
#endif
                    }
                    .padding(.vertical, 4)
                    
                    // Manual URL entry (fallback option)
                    TextField("Or enter image URL", text: $imageURLString)
#if !os(Android)
                        .disableAutocorrection(true)
#endif
                        .font(.body)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .onChange(of: imageURLString) { newValue in
                            // Cancel any previous task
                            imageURLDebounceTask?.cancel()
                            
                            // Don't try to process empty or very short URLs
                            if newValue.count < 10 {
                                // Clear image URL if text is too short
                                if aiSetting.imageURL != nil {
                                    aiSetting.imageURL = nil
                                    urlUpdateCounter += 1
                                }
                                return
                            }
                            
                            // Create new debounce task with 500ms delay
                            imageURLDebounceTask = Task {
                                // Wait for user to stop typing (500ms)
                                try? await Task.sleep(nanoseconds: 500_000_000)
                                
                                // Check if task was cancelled during the delay
                                if Task.isCancelled { return }
                                
                                // Now try to process the URL
                                await MainActor.run {
                                    if let imageURL = URL(string: newValue), imageURL.canOpen {
                                        aiSetting.imageURL = imageURL
                                        // Clear selected image if URL is provided manually
                                        selectedImage = nil
                                        selectedMediaURL = nil
                                        // Increment counter to force view update
                                        urlUpdateCounter += 1
                                    }
                                }
                            }
                        }
                }
                
                Section {
                    Button(action: saveAIBot) {
                        if isSaving || isUploading {
                            ProgressView()
                                .frame(maxWidth: .infinity)
                        } else {
                            Text(isEditMode ? "Update AI Bot" : "Create AI Bot")
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .disabled(aiSetting.name.isEmptyTrimmed || isSaving || isUploading)
                    .font(.body)
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .center)
                    .background(aiSetting.name.isEmptyTrimmed || isSaving || isUploading ? Color.gray.opacity(0.5) : Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(10)
                }
                .listRowBackground(Color.clear)
            }
            .navigationTitle(isEditMode ? "Edit AI Bot" : "Create AI Bot")
            .alert("Success", isPresented: $showSuccessAlert) {
                Button("OK") {
                    if isEditMode.isFalse {
                        resetForm()
                    }
                }
            } message: {
                Text(isEditMode ? "Your AI bot has been updated successfully!" : "Your AI bot has been created successfully!")
            }
            .alert("Error", isPresented: $showErrorAlert) {
                Button("OK") {}
            } message: {
                Text(errorMessage)
            }
            // MediaPicker from SkipKit
            .withMediaPicker(type: pickerType, isPresented: $showMediaPicker, selectedImageURL: $selectedMediaURL)
            .onChange(of: selectedMediaURL) { newURL in
                if let url = newURL {
                    loadImageFromURL(url)
                }
            }
            .onDisappear {
                // Cancel any ongoing tasks when view disappears
                imageURLDebounceTask?.cancel()
                imageURLDebounceTask = nil
            }
        }
    }
}

private extension CreateTabView {
    func loadImageFromURL(_ url: URL) {
        // Load the selected image from the URL
        Task {
            do {
                let data = try Data(contentsOf: url)
                if let image = UIImage(data: data) {
                    await MainActor.run {
                        selectedImage = image
                        // Clear any manual URL input
                        imageURLString = ""
                    }
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    showErrorAlert = true
                }
            }
        }
    }
    
    func resetForm() {
        aiSetting = AISetting(name: "")
        // Cancel any pending URL processing
        imageURLDebounceTask?.cancel()
        imageURLDebounceTask = nil
        imageURLString = ""
        isOpenSource = false
        isPublic = false
        selectedImage = nil
        selectedMediaURL = nil
        urlUpdateCounter = 0  // Reset the counter
    }
    
    func saveAIBot() {
        guard let user = authManager.user else {
            errorMessage = "You must be logged in to \(isEditMode ? "update" : "create") an AI bot"
            showErrorAlert = true
            return
        }
        guard aiSetting.name.notEmptyTrimmed else {
            errorMessage = "Please provide a name for your AI bot"
            showErrorAlert = true
            return
        }
        isSaving = true
        
        if isEditMode.isFalse {
            aiSetting.id = UUID().uuidString
        }
        
        Task {
            do {
                // If there's a selected image, upload it first
                if selectedImage != nil, imageURLString.isEmptyTrimmed {
                    if let downloadURL = try await uploadImageToStorage() {
                        aiSetting.imageURL = downloadURL
                    }
                } else if imageURLString.notEmptyTrimmed {
                    aiSetting.imageURL = URL(string: imageURLString)
                }
                
                // Save or update the AI setting in Firestore
                if isEditMode {
                    // Update existing bot
                    let success = try await FirestoreManager.shared.updateAISetting(aiSetting, userID: user.uid)
                    if success.isFalse {
                        throw NSError(domain: "UpdateError", code: 500, 
                                     userInfo: [NSLocalizedDescriptionKey: "Failed to update AI bot"])
                    }
                } else {
                    // Create new bot
                    let documentID = try await FirestoreManager.shared.saveAISetting(aiSetting, userID: user.uid)
                    aiSetting.id = documentID
                }
                
                await MainActor.run {
                    isSaving = false
                    showSuccessAlert = true
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    isSaving = false
                    showErrorAlert = true
                }
            }
        }
    }
    
    func uploadImageToStorage() async throws -> URL? {
        guard let user = authManager.user, let image = selectedImage else { return nil }
        await MainActor.run {
            isUploading = true
        }
        do {
            let path = StorageManager.shared.generateUniqueFilePath(for: user.uid, fileType: "ai_settings", fileExtension: "jpg")
            let downloadURL = try await StorageManager.shared.uploadImage(image, to: path, compressionQuality: 0.75)
            await MainActor.run {
                isUploading = false
            }
            return downloadURL
        } catch {
            await MainActor.run {
                errorMessage = error.localizedDescription
                isUploading = false
                showErrorAlert = true
            }
            throw error
        }
    }
}
