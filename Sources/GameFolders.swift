import SwiftUI

struct GameFolders: View {
    @Environment(\.candy) private var c
    @ObservedObject var m: Model
    var body: some View {
        CandyScroll {
            paths.padding(.vertical, 6).padding(.horizontal, 3).frame(maxWidth: .infinity, alignment: .leading)
        }
    }
    var paths: some View {
        VStack(alignment: .leading, spacing: 13) {
            Text(
                m.t(
                    "O Orbit busca jogos nas subpastas. Para arquivos ambíguos, como ISO, escolha a plataforma da pasta. Remover uma pasta mantém os arquivos no disco.",
                    "Orbit searches subfolders for games. For files such as ISOs, choose the folder’s platform. Removing a folder keeps its files on disk."
                )
            ).foregroundStyle(c.dim).fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 10) {
                if m.prefs.folders.isEmpty {
                    Text(m.t("Nenhuma pasta adicionada.", "No folders added.")).padding(36)
                }
                ForEach(m.prefs.folders, id: \.self) { path in
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Symbol("folder").foregroundStyle(c.primary)
                            Text(URL(fileURLWithPath: path).lastPathComponent).font(.space(16)).lineLimit(1)
                                .truncationMode(.middle)
                            Spacer()
                            CandySelect(m.prefs.targets[path].map(m.prefs.name) ?? m.t("Automática", "Automatic"))
                            {
                                ([SystemID?.none] + m.configurablePlatforms.map { Optional($0) }).map { target in
                                    CandyChoice(
                                        target.map(m.prefs.name) ?? m.t("Automática", "Automatic"),
                                        checked: m.prefs.targets[path] == target, divider: target == nil
                                    ) {
                                        m.prefs.targets[path] = target
                                        m.save()
                                        m.reload()
                                    }
                                }
                            }.frame(width: 186)
                            Icon("minus", m.t("Remover da biblioteca", "Remove from library")) {
                                m.prefs.folders.removeAll { $0 == path }
                                m.prefs.targets[path] = nil
                                m.save()
                                m.reload()
                            }
                        }
                        Text(path).font(.space(12, .regular)).foregroundStyle(c.dim).textSelection(.enabled)
                        if m.library.issues.contains(path) {
                            HStack(alignment: .top) {
                                Symbol("exclamationmark.triangle.fill", size: 20).foregroundStyle(Color(0xef4c56))
                                Text(
                                    m.t(
                                        "Acesso incompleto. Verifique a pasta ou as permissões do macOS.",
                                        "Limited access. Check the folder or macOS permissions.")
                                )
                                .foregroundStyle(c.ink)
                            }
                        }
                    }.padding(14).background(c.sheet, in: RoundedRectangle(cornerRadius: 14))
                }
            }
        }
    }
}
