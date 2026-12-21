import Foundation

/// Interface language, taken from the system language (Settings › General › Language & Region).
enum Lang: String {
    case en, fr, es, de, ja

    static let current: Lang = {
        for identifier in Locale.preferredLanguages {
            let code = Locale(identifier: identifier).language.languageCode?.identifier
                ?? String(identifier.prefix(2))
            if let lang = Lang(rawValue: code) { return lang }
        }
        return .en
    }()
}

func tr(_ en: String, _ fr: String, _ es: String, _ de: String, _ ja: String) -> String {
    switch Lang.current {
    case .en: return en
    case .fr: return fr
    case .es: return es
    case .de: return de
    case .ja: return ja
    }
}

/// Every interface string.
enum S {
    static var ok: String { "OK" }

    // MARK: Menu
    static var showHidden: String { tr("Show Hidden Icons", "Afficher les icônes masquées", "Mostrar iconos ocultos", "Ausgeblendete Symbole zeigen", "隠したアイコンを表示") }
    static var hideHidden: String { tr("Hide Icons", "Masquer les icônes", "Ocultar iconos", "Symbole ausblenden", "アイコンを隠す") }
    static var showAll: String { tr("Show All Icons", "Afficher toutes les icônes", "Mostrar todos los iconos", "Alle Symbole zeigen", "すべてのアイコンを表示") }
    static var floatingBarMenu: String { tr("Floating Bar", "Barre flottante", "Barra flotante", "Schwebende Leiste", "フローティングバー") }
    static var findItem: String { tr("Find Menu Bar Item…", "Trouver une icône…", "Buscar un icono…", "Symbol suchen …", "メニューバー項目を検索…") }
    static var moodMenu: String { tr("Mood", "Ambiance", "Ambiente", "Stimmung", "ムード") }
    static var profileMenu: String { tr("Profile", "Profil", "Perfil", "Profil", "プロファイル") }
    static var saveProfile: String { tr("Save Current Layout…", "Enregistrer la disposition actuelle…", "Guardar la disposición actual…", "Aktuelle Anordnung sichern …", "現在の配置を保存…") }
    static var deleteProfile: String { tr("Delete", "Supprimer", "Eliminar", "Löschen", "削除") }
    static var saveProfileTitle: String { tr("Save this layout as a profile", "Enregistrer cette disposition comme profil", "Guardar esta disposición como perfil", "Diese Anordnung als Profil sichern", "この配置をプロファイルとして保存") }
    static var saveProfileText: String { tr("Which icons are visible, hidden or in the Floating Bar. Switch profiles from this menu or with ⌃⌥⌘P.", "Quelles icônes sont visibles, masquées ou dans la barre flottante. Changez de profil depuis ce menu ou avec ⌃⌥⌘P.", "Qué iconos están visibles, ocultos o en la barra flotante. Cambia de perfil desde este menú o con ⌃⌥⌘P.", "Welche Symbole sichtbar, ausgeblendet oder in der schwebenden Leiste sind. Wechsle das Profil hier oder mit ⌃⌥⌘P.", "表示・非表示・フローティングバーのアイコン配置。このメニューか ⌃⌥⌘P で切り替えます。") }
    static var profilePlaceholder: String { tr("Work, Presentation…", "Travail, Présentation…", "Trabajo, Presentación…", "Arbeit, Präsentation …", "仕事、プレゼン…") }
    static var hideWhileSharing: String { tr("Keep icons hidden while the screen is shared", "Garder les icônes masquées pendant le partage d'écran", "Mantener los iconos ocultos al compartir la pantalla", "Symbole beim Teilen des Bildschirms ausgeblendet lassen", "画面共有中はアイコンを隠したままにする") }
    static var hideWhileSharingHelp: String { tr("When macOS shows that the screen is shared or recorded, the Floating Bar closes and hovering, clicking or scrolling the menu bar no longer reveals the hidden icons.", "Quand macOS indique que l'écran est partagé ou enregistré, la barre flottante se ferme et survoler, cliquer ou faire défiler la barre des menus ne montre plus les icônes masquées.", "Cuando macOS indica que la pantalla se comparte o se graba, la barra flotante se cierra y los iconos ocultos dejan de aparecer.", "Wenn macOS anzeigt, dass der Bildschirm geteilt oder aufgenommen wird, schließt sich die Leiste und ausgeblendete Symbole erscheinen nicht mehr von selbst.", "画面の共有・収録中はフローティングバーを閉じ、隠したアイコンを自動で表示しません。") }
    static var save: String { tr("Save", "Enregistrer", "Guardar", "Sichern", "保存") }
    static var cancel: String { tr("Cancel", "Annuler", "Cancelar", "Abbrechen", "キャンセル") }
    static var settingsMenu: String { tr("Settings…", "Réglages…", "Ajustes…", "Einstellungen …", "設定…") }
    static var checkUpdates: String { tr("Check for Updates…", "Rechercher des mises à jour…", "Buscar actualizaciones…", "Nach Updates suchen …", "アップデートを確認…") }
    static var quit: String { tr("Quit Lustre", "Quitter Lustre", "Salir de Lustre", "Lustre beenden", "Lustre を終了") }

    // MARK: Sections
    static var sectionVisible: String { tr("Always Visible", "Toujours visibles", "Siempre visibles", "Immer sichtbar", "常に表示") }
    static var sectionHidden: String { tr("Hidden", "Masquées", "Ocultos", "Ausgeblendet", "非表示") }
    static var sectionFloating: String { tr("Removed", "Retirées", "Retirados", "Entfernt", "削除済み") }
    static var sectionVisibleHelp: String { tr("Always shown in the menu bar, never hidden.",
                                               "Toujours affichées dans la barre de menus, jamais masquées.",
                                               "Siempre en la barra de menús, nunca ocultos.",
                                               "Immer in der Menüleiste, nie ausgeblendet.",
                                               "常にメニューバーに表示され、隠れません。") }
    static var sectionHiddenHelp: String { tr("Shown when you click the Lustre icon, then hidden again.",
                                              "Apparaissent quand tu cliques sur l'icône Lustre, puis se cachent à nouveau.",
                                              "Aparecen al hacer clic en el icono de Lustre y luego se ocultan.",
                                              "Erscheinen beim Klick auf das Lustre-Symbol und verschwinden wieder.",
                                              "Lustre アイコンをクリックすると表示され、また隠れます。") }
    static var sectionFloatingHelp: String { tr("Never shown in the menu bar. Still reachable from the Floating Bar: ⌥-click the Lustre icon or press ⌃⌥⌘B.",
                                                "Jamais affichées dans la barre de menus. Toujours accessibles depuis la barre flottante : ⌥-clic sur l'icône Lustre ou ⌃⌥⌘B.",
                                                "Nunca se muestran en la barra de menús. Accesibles desde la barra flotante: ⌥-clic en Lustre o ⌃⌥⌘B.",
                                                "Nie in der Menüleiste. Weiter erreichbar über die schwebende Leiste: ⌥-Klick auf Lustre oder ⌃⌥⌘B.",
                                                "メニューバーには表示されません。フローティングバー（Lustre を ⌥-クリック、または ⌃⌥⌘B）から使えます。") }
    static var floatingEmpty: String { tr("Nothing in the Floating Bar yet", "Rien dans la barre flottante pour l'instant",
                                          "Aún no hay nada en la barra flotante", "Noch nichts in der schwebenden Leiste",
                                          "フローティングバーはまだ空です") }

    // MARK: Search
    static var searchPlaceholder: String { tr("Find a menu bar item", "Trouver une icône de la barre de menus", "Buscar un icono de la barra de menús", "Symbol der Menüleiste suchen", "メニューバー項目を検索") }
    static var searchEmpty: String { tr("No item found", "Aucune icône trouvée", "Ningún icono encontrado", "Kein Symbol gefunden", "見つかりません") }

    // MARK: Settings
    static var settingsTitle: String { tr("Lustre Settings", "Réglages de Lustre", "Ajustes de Lustre", "Lustre-Einstellungen", "Lustre の設定") }
    static var tabGeneral: String { tr("General", "Général", "General", "Allgemein", "一般") }
    static var tabItems: String { tr("Menu Bar Items", "Icônes", "Iconos", "Symbole", "メニューバー項目") }
    static var tabAppearance: String { tr("Appearance", "Apparence", "Apariencia", "Darstellung", "外観") }
    static var tabAbout: String { tr("About", "À propos", "Acerca de", "Über", "情報") }

    static var launchAtLogin: String { tr("Open at login", "Ouvrir à l'ouverture de session", "Abrir al iniciar sesión", "Beim Anmelden öffnen", "ログイン時に開く") }
    static var iconStyle: String { tr("Lustre icon", "Icône de Lustre", "Icono de Lustre", "Lustre-Symbol", "Lustre アイコン") }
    static var iconSparkle: String { tr("Sparkle", "Étincelle", "Destello", "Funke", "きらめき") }
    static var iconChevron: String { tr("Chevron", "Chevron", "Flecha", "Pfeil", "矢印") }
    static var iconDot: String { tr("Dot", "Point", "Punto", "Punkt", "ドット") }

    static var revealHeader: String { tr("Show hidden icons", "Afficher les icônes masquées", "Mostrar iconos ocultos", "Ausgeblendete Symbole zeigen", "隠したアイコンの表示") }
    static var onClick: String { tr("When clicking an empty area of the menu bar", "En cliquant sur un espace vide de la barre de menus",
                                    "Al hacer clic en un espacio vacío de la barra de menús", "Beim Klick auf eine leere Stelle der Menüleiste",
                                    "メニューバーの空いている所をクリックしたとき") }
    static var onHover: String { tr("When hovering over an empty area of the menu bar", "En survolant un espace vide de la barre de menus",
                                    "Al pasar sobre un espacio vacío de la barra de menús", "Beim Überfahren einer leeren Stelle der Menüleiste",
                                    "メニューバーの空いている所にポインタを置いたとき") }
    static var onScroll: String { tr("When scrolling over the menu bar", "En faisant défiler sur la barre de menus",
                                     "Al desplazarse sobre la barra de menús", "Beim Scrollen über der Menüleiste",
                                     "メニューバー上でスクロールしたとき") }
    static var autoRehide: String { tr("Hide them again automatically", "Les masquer à nouveau automatiquement",
                                       "Volver a ocultarlos automáticamente", "Automatisch wieder ausblenden", "自動的にまた隠す") }
    static func afterSeconds(_ n: Int) -> String { tr("After \(n) s", "Après \(n) s", "Tras \(n) s", "Nach \(n) s", "\(n) 秒後") }

    static var floatingHeader: String { tr("Removed icons", "Icônes retirées", "Iconos retirados", "Entfernte Symbole", "削除したアイコン") }
    static var floatingEnable: String { tr("Allow removing icons from the menu bar", "Permettre de retirer des icônes de la barre de menus", "Permitir retirar iconos de la barra de menús", "Symbole aus der Menüleiste entfernen erlauben", "メニューバーからアイコンを削除できるようにする") }
    static var floatingHelp: String { tr("Removed icons (left of the dotted ⋮ separator) never appear in the menu bar. If you need one, it's in the Floating Bar: ⌥-click the Lustre icon or press ⌃⌥⌘B.",
                                         "Les icônes retirées (à gauche du séparateur en pointillés ⋮) n'apparaissent jamais dans la barre de menus. Si tu en as besoin, elles sont dans la barre flottante : ⌥-clic sur l'icône Lustre ou ⌃⌥⌘B.",
                                         "Los iconos retirados (a la izquierda de ⋮) nunca aparecen en la barra de menús. Si necesitas uno, está en la barra flotante: ⌥-clic en Lustre o ⌃⌥⌘B.",
                                         "Entfernte Symbole (links vom Trenner ⋮) erscheinen nie in der Menüleiste. Bei Bedarf sind sie in der schwebenden Leiste: ⌥-Klick auf Lustre oder ⌃⌥⌘B.",
                                         "削除したアイコン（⋮ の左）はメニューバーに表示されません。必要なときはフローティングバー（Lustre を ⌥-クリック、または ⌃⌥⌘B）から。") }

    static var shortcutsHeader: String { tr("Keyboard shortcuts", "Raccourcis clavier", "Atajos de teclado", "Tastenkürzel", "キーボードショートカット") }
    static var shortcutsEnable: String { tr("Global shortcuts", "Raccourcis globaux", "Atajos globales", "Globale Kurzbefehle", "グローバルショートカット") }
    static var scToggle: String { tr("Show or hide the hidden icons", "Afficher ou masquer les icônes masquées", "Mostrar u ocultar los iconos ocultos", "Ausgeblendete Symbole ein-/ausblenden", "隠したアイコンの表示／非表示") }
    static var scFloating: String { tr("Open the Floating Bar", "Ouvrir la barre flottante", "Abrir la barra flotante", "Schwebende Leiste öffnen", "フローティングバーを開く") }
    static var scSearch: String { tr("Find a menu bar item", "Trouver une icône", "Buscar un icono", "Symbol suchen", "メニューバー項目を検索") }

    static var permissionsHeader: String { tr("Permissions", "Autorisations", "Permisos", "Berechtigungen", "アクセス権") }
    static var accessibility: String { tr("Accessibility", "Accessibilité", "Accesibilidad", "Bedienungshilfen", "アクセシビリティ") }
    static var accessibilityHelp: String { tr("Needed to find, open and rearrange menu bar icons.",
                                              "Nécessaire pour trouver, ouvrir et ranger les icônes.",
                                              "Necesario para buscar, abrir y ordenar los iconos.",
                                              "Nötig, um Symbole zu finden, zu öffnen und anzuordnen.",
                                              "アイコンの検索・オープン・並べ替えに必要です。") }
    static var screenRecording: String { tr("Screen Recording", "Enregistrement de l'écran", "Grabación de pantalla", "Bildschirmaufnahme", "画面収録") }
    static var screenRecordingHelp: String { tr("Optional: shows the real icons in the Floating Bar and in search.",
                                                "Facultatif : affiche les vraies icônes dans la barre flottante et la recherche.",
                                                "Opcional: muestra los iconos reales en la barra flotante y la búsqueda.",
                                                "Optional: zeigt die echten Symbole in der Leiste und in der Suche.",
                                                "任意：フローティングバーと検索で実際のアイコンを表示します。") }
    static var granted: String { tr("Granted", "Accordée", "Concedido", "Erteilt", "許可済み") }
    static var grant: String { tr("Grant…", "Autoriser…", "Permitir…", "Erlauben …", "許可…") }

    static var itemsHelp: String { tr("Choose for each icon: always visible, hidden (shown when you click the Lustre icon) or removed.",
                                      "Choisis pour chaque icône : toujours visible, masquée (affichée d'un clic sur l'icône Lustre) ou retirée.",
                                      "Elige para cada icono: siempre visible, oculto (se muestra con un clic en Lustre) o retirado.",
                                      "Wähle für jedes Symbol: immer sichtbar, ausgeblendet (per Klick auf Lustre) oder entfernt.",
                                      "アイコンごとに選択：常に表示、非表示（Lustre をクリックで表示）、削除。") }
    static var refresh: String { tr("Refresh", "Actualiser", "Actualizar", "Aktualisieren", "更新") }
    static var needsAccessibility: String { tr("Grant Accessibility to list and arrange menu bar icons.",
                                               "Autorise l'accessibilité pour lister et ranger les icônes.",
                                               "Concede Accesibilidad para listar y ordenar los iconos.",
                                               "Erlaube die Bedienungshilfen, um Symbole aufzulisten und anzuordnen.",
                                               "アイコンの一覧と並べ替えにはアクセシビリティを許可してください。") }
    static var realIcons: String { tr("Show the real icons (Screen Recording)", "Afficher les vraies icônes (enregistrement de l'écran)",
                                      "Mostrar los iconos reales (grabación de pantalla)", "Echte Symbole zeigen (Bildschirmaufnahme)",
                                      "実際のアイコンを表示（画面収録）") }

    static var zoneVisibleShort: String { tr("Visible", "Visible", "Visible", "Sichtbar", "表示") }
    static var zoneHiddenShort: String { tr("Hidden", "Masquée", "Oculto", "Ausgeblendet", "非表示") }
    static var zoneRemovedShort: String { tr("Removed", "Retirée", "Retirado", "Entfernt", "削除") }

    // MARK: Appearance
    static var moodsHeader: String { tr("Moods", "Ambiances", "Ambientes", "Stimmungen", "ムード") }
    static var dayMood: String { tr("Day", "Jour", "Día", "Tag", "昼") }
    static var nightMood: String { tr("Night", "Nuit", "Noche", "Nacht", "夜") }
    static var switchMode: String { tr("Switch", "Bascule", "Cambio", "Wechsel", "切り替え") }
    static var switchOff: String { tr("Always use the day mood", "Toujours l'ambiance de jour", "Siempre el ambiente de día", "Immer die Tagesstimmung", "常に昼のムード") }
    static var switchAppearance: String { tr("With light and dark appearance", "Avec l'apparence claire ou sombre", "Con la apariencia clara u oscura", "Mit hellem und dunklem Erscheinungsbild", "ライト／ダークに合わせる") }
    static var switchSchedule: String { tr("On a schedule", "Selon un horaire", "Según un horario", "Nach Zeitplan", "スケジュール") }
    static var dayStarts: String { tr("Day starts at", "Le jour commence à", "El día empieza a las", "Tag beginnt um", "昼の開始") }
    static var nightStarts: String { tr("Night starts at", "La nuit commence à", "La noche empieza a las", "Nacht beginnt um", "夜の開始") }
    static var editMood: String { tr("Edit a mood", "Modifier une ambiance", "Editar un ambiente", "Stimmung bearbeiten", "ムードを編集") }
    static var newMood: String { tr("New Mood", "Nouvelle ambiance", "Nuevo ambiente", "Neue Stimmung", "新しいムード") }
    static var duplicate: String { tr("Duplicate", "Dupliquer", "Duplicar", "Duplizieren", "複製") }
    static var delete: String { tr("Delete", "Supprimer", "Eliminar", "Löschen", "削除") }
    static var moodName: String { tr("Name", "Nom", "Nombre", "Name", "名前") }
    static var style: String { tr("Style", "Style", "Estilo", "Stil", "スタイル") }
    static var styleNone: String { tr("Native", "Natif", "Nativo", "Nativ", "標準") }
    static var styleTint: String { tr("Tint", "Teinte", "Tinte", "Farbton", "色合い") }
    static var styleGradient: String { tr("Gradient", "Dégradé", "Degradado", "Verlauf", "グラデーション") }
    static var styleGlass: String { tr("Liquid Glass", "Liquid Glass", "Liquid Glass", "Liquid Glass", "Liquid Glass") }
    static var color: String { tr("Color", "Couleur", "Color", "Farbe", "色") }
    static var color2: String { tr("Second color", "Seconde couleur", "Segundo color", "Zweite Farbe", "2番目の色") }
    static var opacity: String { tr("Intensity", "Intensité", "Intensidad", "Intensität", "強さ") }
    static var shape: String { tr("Shape", "Forme", "Forma", "Form", "形") }
    static var shapeFull: String { tr("Full bar", "Barre entière", "Barra completa", "Ganze Leiste", "全体") }
    static var shapeSplit: String { tr("Split", "Scindée", "Dividida", "Geteilt", "分割") }
    static var cornerRadius: String { tr("Corners", "Coins", "Esquinas", "Ecken", "角の丸み") }
    static var inset: String { tr("Margin", "Marge", "Margen", "Abstand", "余白") }
    static var border: String { tr("Border", "Bordure", "Borde", "Rahmen", "枠線") }
    static var borderColor: String { tr("Border color", "Couleur de la bordure", "Color del borde", "Rahmenfarbe", "枠線の色") }
    static var shadow: String { tr("Shadow", "Ombre", "Sombra", "Schatten", "影") }
    static var appearanceTip: String { tr("Lustre draws behind the menu bar, so it never covers a menu or an icon. Keep “Reduce transparency” off for the best effect.",
                                          "Lustre dessine derrière la barre de menus : il ne recouvre jamais un menu ni une icône. Laisse « Réduire la transparence » désactivé pour un meilleur rendu.",
                                          "Lustre dibuja detrás de la barra de menús, sin tapar menús ni iconos. Deja «Reducir transparencia» desactivado para un mejor efecto.",
                                          "Lustre zeichnet hinter der Menüleiste und verdeckt nie ein Menü oder Symbol. Lass „Transparenz reduzieren“ aus für den besten Effekt.",
                                          "Lustre はメニューバーの後ろに描画するので、メニューやアイコンを隠しません。「透明度を下げる」はオフにしてください。") }

    // MARK: About
    static var tagline: String { tr("A tidy, stylish menu bar", "Une barre de menus rangée et stylée", "Una barra de menús ordenada y con estilo", "Eine aufgeräumte, schicke Menüleiste", "整って美しいメニューバー") }
    static func version(_ v: String) -> String { tr("Version \(v)", "Version \(v)", "Versión \(v)", "Version \(v)", "バージョン \(v)") }
    static var autoUpdates: String { tr("Check for updates automatically", "Rechercher les mises à jour automatiquement", "Buscar actualizaciones automáticamente", "Automatisch nach Updates suchen", "自動的にアップデートを確認") }
    static var sourceCode: String { tr("Source code on GitHub", "Code source sur GitHub", "Código fuente en GitHub", "Quellcode auf GitHub", "GitHub のソースコード") }
    static var license: String { tr("Free and open source (MIT)", "Gratuit et open source (MIT)", "Gratis y de código abierto (MIT)", "Kostenlos und quelloffen (MIT)", "無料・オープンソース（MIT）") }

    // MARK: Order check
    static var orderTitle: String { tr("Lustre's icons are in the wrong order", "Les éléments de Lustre sont dans le mauvais ordre",
                                       "Los elementos de Lustre están en mal orden", "Lustres Elemente sind falsch angeordnet",
                                       "Lustre の項目の順序が正しくありません") }
    static var orderText: String { tr("Hold ⌘ and drag the ✦ icon so it sits to the right of the | separator (and ⋮ to the left of |). Until then, Lustre won't hide anything.",
                                      "Maintiens ⌘ et glisse l'icône ✦ pour qu'elle soit à droite du séparateur | (et ⋮ à gauche de |). D'ici là, Lustre ne masque rien.",
                                      "Mantén ⌘ y arrastra ✦ a la derecha del separador | (y ⋮ a la izquierda de |). Hasta entonces, Lustre no ocultará nada.",
                                      "Halte ⌘ und ziehe ✦ rechts neben den Trenner | (und ⋮ links davon). Bis dahin blendet Lustre nichts aus.",
                                      "⌘ を押しながら ✦ を区切り | の右へ（⋮ は | の左へ）ドラッグしてください。それまで Lustre は何も隠しません。") }

    // MARK: Welcome
    static var welcomeTitle: String { tr("Welcome to Lustre", "Bienvenue dans Lustre", "Te damos la bienvenida a Lustre", "Willkommen bei Lustre", "Lustre へようこそ") }
    static var welcomeText: String { tr("Hold ⌘ and drag menu bar icons to the left of the | separator to hide them, or to the left of the ⋮ separator to put them in the Floating Bar. Click the ✦ icon to show them.\n\nAllow Accessibility so Lustre can find, open and arrange your icons.",
                                        "Maintiens ⌘ et glisse des icônes de la barre de menus à gauche du séparateur | pour les masquer, ou à gauche du séparateur ⋮ pour les mettre dans la barre flottante. Clique sur l'icône ✦ pour les afficher.\n\nAutorise l'accessibilité pour que Lustre puisse trouver, ouvrir et ranger tes icônes.",
                                        "Mantén ⌘ y arrastra iconos a la izquierda del separador | para ocultarlos, o del separador ⋮ para ponerlos en la barra flotante. Haz clic en ✦ para mostrarlos.\n\nPermite Accesibilidad para que Lustre pueda buscar, abrir y ordenar tus iconos.",
                                        "Halte ⌘ gedrückt und ziehe Symbole links vom Trenner |, um sie auszublenden, oder links vom Trenner ⋮ für die schwebende Leiste. Klicke auf ✦, um sie zu zeigen.\n\nErlaube die Bedienungshilfen, damit Lustre deine Symbole finden, öffnen und anordnen kann.",
                                        "⌘ を押しながらアイコンを | の左へドラッグすると隠れ、⋮ の左へ置くとフローティングバーに入ります。✦ をクリックで表示。\n\nアイコンの検索・オープン・整理のため、アクセシビリティを許可してください。") }
    static var welcomeGrant: String { tr("Allow Accessibility…", "Autoriser l'accessibilité…", "Permitir Accesibilidad…", "Bedienungshilfen erlauben …", "アクセシビリティを許可…") }
    static var welcomeLater: String { tr("Not Now", "Plus tard", "Ahora no", "Nicht jetzt", "後で") }
}
