import SwiftUI

struct PlatformEditor: View {
    @Environment(\.candy) private var c
    @ObservedObject var m: Model
    let id: SystemID
    @State private var name: String
    @State private var formats: String
    @State private var emulator: String?
    @State private var folder: String?
    @FocusState private var focus: Field?
    private enum Field { case name, formats }

    init(m: Model, id: SystemID) {
        self.m = m
        self.id = id
        let saved = m.prefs.customPlatforms?[id.id]
        _name = State(initialValue: saved?.name ?? "")
        _formats = State(initialValue: saved?.formats.joined(separator: ", ") ?? "")
        _emulator = State(initialValue: m.prefs.selected[id.id])
    }
    private var creating: Bool { m.prefs.customPlatforms?[id.id] == nil }
    private var title: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var duplicate: Bool { m.platformNameTaken(title, except: id) }
    private var valid: Bool {
        !title.isEmpty && title.count <= 48 && !duplicate && CustomPlatform.parseFormats(formats) != nil
    }
    private func save() {
        guard valid else { return }
        m.savePlatform(id, name: title, extensions: formats, emulator: emulator, folder: folder)
    }
    private func chooseFolder() {
        let pick = NSOpenPanel()
        pick.canChooseFiles = false
        pick.canChooseDirectories = true
        pick.prompt = m.t("Selecionar", "Choose")
        pick.message = m.t(
            "Escolha uma pasta exclusiva desta plataforma.", "Choose a folder dedicated to this platform.")
        if pick.runModal() == .OK { folder = pick.url?.path }
    }
    private func field(_ label: String, _ hint: String, _ value: Binding<String>, _ key: Field) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(label)
            TextField(hint, text: value).textFieldStyle(.plain)
                .focused($focus, equals: key).padding(.horizontal, 13).frame(height: 36)
                .modifier(
                    CandyField(
                        focused: focus == key,
                        invalid: key == .name
                            ? (duplicate || title.count > 48)
                            : (!formats.isEmpty && CustomPlatform.parseFormats(formats) == nil))
                ).accessibilityLabel(label)
                .onSubmit {
                    if key == .name { focus = .formats } else { save() }
                }
        }
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(creating ? m.t("Nova plataforma", "New platform") : m.t("Editar plataforma", "Edit platform"))
                .font(.space(19, .bold)).padding(.top, 4)
            VStack(alignment: .leading, spacing: 10) {
                field(m.t("Nome", "Name"), m.t("Ex. Dreamcast", "e.g. Dreamcast"), $name, .name)
                field(m.t("Extensões de jogos", "Game file extensions"), "gdi, cdi, chd", $formats, .formats)
                Group {
                    if duplicate {
                        Text(
                            m.t(
                                "Esse nome já existe. Escolha outro nome.",
                                "Name already taken. Choose another name."))
                    } else if title.count > 48 {
                        Text(m.t("Use até 48 caracteres no nome.", "Use up to 48 characters for the name."))
                    } else if !formats.isEmpty && CustomPlatform.parseFormats(formats) == nil {
                        Text(
                            m.t(
                                "Use extensões sem curingas. A extensão .app é exclusiva do Mac.",
                                "Use extensions without wildcards. Only Mac uses .app."))
                    } else {
                        Text(
                            m.t(
                                "Separe as extensões com vírgulas ou espaços.",
                                "Separate extensions with commas or spaces."))
                    }
                }.font(.space(13)).foregroundStyle(c.dim)
                CandySeparator()
                HStack {
                    GlyphLabel(m.t("Emulador", "Emulator"), "gamecontroller")
                    Spacer()
                    CandySelect(emulator.map(appName) ?? m.t("Escolher depois", "Choose later")) {
                        [
                            CandyChoice(m.t("Escolher depois", "Choose later"), checked: emulator == nil) {
                                emulator = nil
                            }
                        ]
                            + m.library.apps.map { path in
                                CandyChoice(appName(path), checked: emulator == path) { emulator = path }
                            } + [
                                CandyChoice(
                                    m.t("Outro aplicativo…", "Other application…"), "folder", divider: true
                                ) {
                                    if let url = m.pickEmulator(title) { emulator = url.path }
                                }
                            ]
                    }.frame(width: 230, height: 30)
                }
                HStack {
                    GlyphLabel(
                        creating ? m.t("Pasta de jogos", "Game folder") : m.t("Adicionar pasta", "Add folder"),
                        "folder"
                    ).fixedSize()
                    Spacer()
                    if let folder {
                        Text(folder).lineLimit(1).truncationMode(.middle).font(.space(12)).candyTip(folder)
                        Button {
                            self.folder = nil
                        } label: {
                            Symbol("xmark", size: 14)
                        }
                        .buttonStyle(Tactile()).accessibilityLabel(m.t("Limpar seleção", "Clear selection"))
                    }
                    Button(m.t("Escolher…", "Choose…"), action: chooseFolder).fixedSize()
                        .buttonStyle(CandyKey(compact: true, padded: true))
                }
                Text(
                    folder != nil
                        ? m.t(
                            "Ao salvar, esta pasta ficará vinculada apenas a esta plataforma.",
                            "Saving assigns this folder exclusively to this platform.")
                        : m.t(
                            "Para formatos compartilhados, como CHD, escolha uma pasta exclusiva.",
                            "For shared formats like CHD, choose a dedicated folder.")
                )
                .font(.space(13)).foregroundStyle(c.dim).fixedSize(horizontal: false, vertical: true)
            }.padding(16).background(c.sheet, in: RoundedRectangle(cornerRadius: 14))
            Spacer(minLength: 0)
            HStack {
                Button(m.t("Cancelar", "Cancel")) { m.editingPlatform = nil }
                    .buttonStyle(CandyKey(compact: true, padded: true))
                Spacer()
                Button(creating ? m.t("Criar plataforma", "Create platform") : m.t("Salvar", "Save"), action: save)
                    .buttonStyle(CandyKey(main: true, padded: true)).disabled(!valid)
            }
        }.onAppear { focus = .name }
    }
}
