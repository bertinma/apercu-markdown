// L'application ne fait que porter l'extension Coup d'œil.
import Cocoa

NSApplication.shared.setActivationPolicy(.regular)
NSApplication.shared.activate()

let message = NSAlert()
message.messageText = "L'aperçu Markdown est installé."
message.informativeText = "Sélectionne un fichier .md dans le Finder et appuie sur Espace."
message.runModal()
