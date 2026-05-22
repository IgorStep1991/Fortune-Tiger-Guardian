import SwiftUI

struct JournalView: View {
    @EnvironmentObject private var appState: AppState
    @State private var editingRecordID: UUID?
    @State private var noteDraft = ""

    var body: some View {
        VStack(spacing: 18) {
            OrnamentalTitle(text: "Journal")
                .padding(.top, 88)

            if appState.records.isEmpty {
                Spacer()
                VStack(spacing: 18) {
                    AssetGraphicView(name: "journal_empty_state", mode: .contain, fallbackSymbol: "pawprint")
                        .frame(width: 132, height: 132)
                    Text("The log is empty. Create sessions and track them here")
                        .font(.title3.weight(.heavy))
                        .foregroundStyle(.yellow)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 36)
                    TigerButton(title: "Start First Session", systemImage: "play.fill") {
                        appState.selectedTab = .session
                    }
                    .padding(.horizontal, 52)
                }
                Spacer()
            } else {
                ScrollView {
                    LazyVStack(spacing: 14) {
                        ForEach(appState.records) { record in
                            JournalCard(
                                record: record,
                                isEditingNote: editingRecordID == record.id,
                                noteDraft: $noteDraft,
                                editNote: {
                                    beginEditing(record)
                                },
                                deleteRecord: {
                                    if editingRecordID == record.id {
                                        endEditing()
                                    }
                                    appState.deleteRecord(record)
                                },
                                cancelNote: {
                                    endEditing()
                                },
                                saveNote: {
                                    appState.saveNote(noteDraft.trimmingCharacters(in: .whitespacesAndNewlines), for: record)
                                    endEditing()
                                }
                            )
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 20)
                }
            }
        }
    }

    private func beginEditing(_ record: SessionRecord) {
        editingRecordID = record.id
        noteDraft = record.note
    }

    private func endEditing() {
        editingRecordID = nil
        noteDraft = ""
        dismissKeyboard()
    }

    private func dismissKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}

struct JournalCard: View {
    let record: SessionRecord
    let isEditingNote: Bool
    @Binding var noteDraft: String
    let editNote: () -> Void
    let deleteRecord: () -> Void
    let cancelNote: () -> Void
    let saveNote: () -> Void
    @State private var dragOffset: CGFloat = 0

    private var dateText: String {
        record.date.formatted(.dateTime.month(.abbreviated).day().year().hour().minute())
    }

    var body: some View {
        ZStack(alignment: .trailing) {
            HStack {
                Spacer()
                VStack(spacing: 4) {
                    Image("journal_action_delete")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 32, height: 32)
                    Text("Delete")
                        .font(.caption2.weight(.heavy))
                }
                .foregroundStyle(Color.guardianRed)
                .frame(width: 74)
                .padding(.trailing, 6)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            cardContent
                .offset(x: dragOffset)
                .contentShape(Rectangle())
                .onTapGesture {
                    guard !isEditingNote else { return }
                    editNote()
                }
                .gesture(
                    DragGesture(minimumDistance: 18, coordinateSpace: .local)
                        .onChanged { value in
                            guard !isEditingNote, value.translation.width < 0 else { return }
                            dragOffset = max(-92, value.translation.width)
                        }
                        .onEnded { value in
                            guard !isEditingNote else { return }
                            if dragOffset < -72 || value.predictedEndTranslation.width < -120 {
                                withAnimation(.easeIn(duration: 0.16)) {
                                    dragOffset = -420
                                }
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
                                    deleteRecord()
                                }
                            } else {
                                withAnimation(.spring(response: 0.22, dampingFraction: 0.88)) {
                                    dragOffset = 0
                                }
                            }
                        }
                )
        }
        .clipped()
    }

    private var cardContent: some View {
        ParchmentCard(backgroundAssetName: "panel_journal_card_bg") {
            HStack(alignment: .top, spacing: 12) {
                AssetGraphicView(name: record.mood.journalAvatarAssetName, mode: .cover, fallbackSymbol: "pawprint.circle.fill")
                    .frame(width: 58, height: 58)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(.orange, lineWidth: 2))

                VStack(alignment: .leading, spacing: 6) {
                    Text("\(dateText) - \(record.platform)")
                        .font(.caption.weight(.semibold))
                    Text("Results: \(record.profit.signedCurrencyText)")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(record.profit >= 0 ? Color.guardianGreen : Color.red)
                    HStack {
                        Text("Dominant Symbol:")
                            .font(.subheadline.weight(.semibold))
                        if let dominant = record.dominantSymbol {
                            Image(dominant.imageAssetName)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 42, height: 42)
                                .accessibilityLabel(dominant.title)
                        } else {
                            Text("None")
                                .font(.subheadline.weight(.bold))
                        }
                    }
                    if record.limitTriggered {
                        Label("Limit triggered", systemImage: "exclamationmark.triangle.fill")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.red)
                    }
                }
                Spacer()
            }

            if isEditingNote {
                InlineNoteEditor(
                    noteDraft: $noteDraft,
                    originalNote: record.note,
                    cancelAction: cancelNote,
                    saveAction: saveNote
                )
            } else if !record.note.isEmpty {
                VStack(alignment: .trailing, spacing: 10) {
                    ZStack(alignment: .topLeading) {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(.white.opacity(0.5))
                        Text(record.note)
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 10)
                            .padding(.top, 8)
                            .padding(.trailing, 50)
                        Text("\(record.note.count)/120")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                            .padding(.trailing, 10)
                            .padding(.bottom, 8)
                    }
                    .frame(height: 74)

                    Button(action: editNote) {
                        Text("Edit")
                            .font(.headline.weight(.heavy))
                            .foregroundStyle(.yellow)
                            .frame(width: 120, height: 42)
                            .background(
                                Image("button_small_bg")
                                    .resizable(capInsets: EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12), resizingMode: .stretch)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

struct InlineNoteEditor: View {
    @Binding var noteDraft: String
    let originalNote: String
    let cancelAction: () -> Void
    let saveAction: () -> Void

    var body: some View {
        VStack(alignment: .trailing, spacing: 10) {
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(.white.opacity(0.5))
                TextEditor(text: $noteDraft)
                    .font(.subheadline.weight(.semibold))
                    .scrollContentBackground(.hidden)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .frame(height: 74)
                    .onChange(of: noteDraft) { _, newValue in
                        if newValue.count > 120 {
                            noteDraft = String(newValue.prefix(120))
                        }
                    }

                if noteDraft.isEmpty {
                    Text("Add a note")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(.top, 10)
                        .padding(.leading, 16)
                        .allowsHitTesting(false)
                }

                Text("\(noteDraft.count)/120")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .padding(.trailing, 10)
                    .padding(.bottom, 8)
                    .allowsHitTesting(false)
            }
            .frame(height: 74)

            HStack(spacing: 22) {
                Button(action: cancelAction) {
                    Text("Cancel")
                        .font(.headline.weight(.heavy))
                        .foregroundStyle(.primary)
                        .underline()
                }
                .buttonStyle(.plain)

                Button(action: saveAction) {
                    Text("Save Note")
                        .font(.headline.weight(.heavy))
                        .foregroundStyle(.yellow)
                        .frame(width: 128, height: 42)
                        .background(
                            Image("button_small_bg")
                                .resizable(capInsets: EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12), resizingMode: .stretch)
                        )
                }
                .buttonStyle(.plain)
                .disabled(noteDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && originalNote.isEmpty)
                .opacity(noteDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && originalNote.isEmpty ? 0.55 : 1)
            }
        }
    }
}
