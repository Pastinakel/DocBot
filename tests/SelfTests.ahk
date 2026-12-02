; DocBot — losstaand zelftestpakket voor schema-migratielogica.
;
; Bevat alleen functiedefinities; deze regels voeren niets uit tijdens een
; normale start. Ze worden pas aangeroepen via de --selftest-poort direct
; ná ValidateLocalConfiguration() in DocBot.ahk (vóór AppVersion, vóór elke
; GUI-, gebruikersdata- of netwerktoegang), en alleen wanneer DocBot met dat
; expliciete argument wordt gestart. Een dubbelklik op de gecompileerde
; executable of een normale ontwikkelstart bereikt deze code nooit.
;
; Getest wordt uitsluitend pure logica die geen bestands-I/O, GUI of
; netwerk aanraakt: het lezen/afwijzen van schemaVersion-waarden
; (ReadSchemaVersion / RejectNewerSchemaVersion, gedefinieerd vlak vóór
; InitializeBundledPackages() in DocBot.ahk), de idempotentie van de
; eenmalige standaardwaarde-migraties voor persoonlijke hotstrings en
; snelkiesnummers (AddMissingDefaultHotstrings / AddMissingDefaultSpeedDials),
; de eenmalige, waardegematchte typefoutcorrecties op een standaard-hotstring
; (FixKnownDefaultHotstringTypos / FixKnownDefaultHotstringPrefixTypos;
; docs/MIGRATIONS.md schema 6/7),
; de gebruikersprofielkeuze (GetUserDataProfile; docs/DECISIONS.md D-056),
; de telefoonnummernormalisatie (NormalizePhoneNumber en de interne/externe
; varianten, NormalizeSmsPhoneNumber) en de standaardlog-opschoonclassificatie
; (ClassifyDebugLogChunk; docs/DECISIONS.md D-062) en de herkenning van
; genegeerde klembordbronnen zoals TeleQ (MatchIgnoredClipboardSource;
; docs/DECISIONS.md D-072), en de pure logica van toetsreeksen: stappen,
; sneltoetsen, programmanamen, items en de bibliotheek
; (ParseKeySequenceStep e.v.; docs/DECISIONS.md D-081).
; Dit dekt bewust niet de bestands-I/O, GUI-vernieuwing of showMessage-paden
; van LoadHotstringsFromJson/LoadSpeedDialFromJson zelf, en ook niet de
; daadwerkelijke profiel-bootstrapkopie (InitializeUserStorage) — dat vereist
; Windows-functionele validatie (D-037).
;
; "Idempotent" betekent hier alleen: een tweede aanroep op dezelfde lijst
; voegt niets dubbel toe. Dat een eenmaal door de gebruiker verwijderde
; standaardwaarde niet vanzelf terugkomt, is geen eigenschap van deze
; functies maar van de aanroepende migratiepoort (`if schemaVersion < N`)
; die ze maar één keer per bestand aanroept — zie docs/DECISIONS.md D-010
; en docs/MIGRATIONS.md.
;
; Zie tests/README.md voor hoe dit pakket lokaal en in CI wordt uitgevoerd.

RunSelfTests() {
    results := SelfTestResults()

    RunSelfTestCase(results, "TestReadSchemaVersion", TestReadSchemaVersion)
    RunSelfTestCase(results, "TestRejectNewerSchemaVersion", TestRejectNewerSchemaVersion)
    RunSelfTestCase(results, "TestNormalizeHotstringItemIdempotency", TestNormalizeHotstringItemIdempotency)
    RunSelfTestCase(results, "TestAddMissingDefaultHotstringsIdempotency", TestAddMissingDefaultHotstringsIdempotency)
    RunSelfTestCase(results, "TestFixKnownDefaultHotstringTypos", TestFixKnownDefaultHotstringTypos)
    RunSelfTestCase(results, "TestFixKnownDefaultHotstringPrefixTypos", TestFixKnownDefaultHotstringPrefixTypos)
    RunSelfTestCase(results, "TestAddMissingDefaultSpeedDialsIdempotency", TestAddMissingDefaultSpeedDialsIdempotency)
    RunSelfTestCase(results, "TestCreateSpeedDialEntryDefaults", TestCreateSpeedDialEntryDefaults)
    RunSelfTestCase(results, "TestGetUserDataProfile", TestGetUserDataProfile)
    RunSelfTestCase(results, "TestGetUserRegistryKey", TestGetUserRegistryKey)
    RunSelfTestCase(results, "TestNormalizePhoneNumberInternal", TestNormalizePhoneNumberInternal)
    RunSelfTestCase(results, "TestNormalizePhoneNumberExternal", TestNormalizePhoneNumberExternal)
    RunSelfTestCase(results, "TestNormalizePhoneNumber", TestNormalizePhoneNumber)
    RunSelfTestCase(results, "TestNormalizeSmsPhoneNumber", TestNormalizeSmsPhoneNumber)
    RunSelfTestCase(results, "TestClassifyDebugLogChunk", TestClassifyDebugLogChunk)
    RunSelfTestCase(results, "TestMatchIgnoredClipboardSource", TestMatchIgnoredClipboardSource)
    RunSelfTestCase(results, "TestParseKeySequenceStep", TestParseKeySequenceStep)
    RunSelfTestCase(results, "TestParseKeySequenceSteps", TestParseKeySequenceSteps)
    RunSelfTestCase(results, "TestKeySequenceHotkey", TestKeySequenceHotkey)
    RunSelfTestCase(results, "TestNormalizeKeySequenceProcess", TestNormalizeKeySequenceProcess)
    RunSelfTestCase(results, "TestNormalizeKeySequenceItem", TestNormalizeKeySequenceItem)
    RunSelfTestCase(results, "TestParseKeySequenceLibraryDocument", TestParseKeySequenceLibraryDocument)

    logText := ""
    for _, line in results["lines"]
        logText .= line "`n"
    logText .= Format(
        "`n{1} test(s), {2} geslaagd, {3} mislukt.`n",
        results["total"],
        results["passed"],
        results["total"] - results["passed"]
    )

    ; AutoHotkey64.exe is een GUI-subsysteem-executable; of FileAppend(...,
    ; "*") daadwerkelijk naar een omgeleide stdout schrijft is (nog) niet op
    ; Windows bevestigd (zie docs/DECISIONS.md D-053). Het resultatenbestand
    ; in %TEMP% is daarom de primaire, betrouwbaardere uitvoer — net als de
    ; bestaande tijdelijke diagnostiekbestanden (D-041/D-044). Schrijffouten
    ; naar beide mogen de exitcode nooit beïnvloeden; die weerspiegelt
    ; uitsluitend het echte testresultaat.
    logPath := SelfTestLogPath()
    if FileExist(logPath)
        try FileDelete(logPath)
    try FileAppend(logText, logPath, "UTF-8-RAW")
    try FileAppend(logText, "*")

    return results["passed"] = results["total"] ? 0 : 1
}

; %TEMP%\docbot-selftest-results.txt — leesbaar door de CI-stap ná
; WaitForExit, ongeacht of stdout-omleiding voor dit GUI-subsysteemproces
; werkt. Wordt bij elke --selftest-run overschreven, niet aangevuld.
SelfTestLogPath() {
    return A_Temp "\docbot-selftest-results.txt"
}

SelfTestResults() {
    return Map("total", 0, "passed", 0, "lines", [])
}

; Vangt een onverwachte fout in één testfunctie op, zodat die als een
; duidelijke FAIL-regel wordt gerapporteerd in plaats van het hele
; --selftest-proces te laten crashen op een blokkerend Windows-
; foutdialoogvenster (dezelfde klasse risico als D-040 voor /Validate).
RunSelfTestCase(results, name, testFn) {
    try
        testFn(results)
    catch as testError {
        results["total"] += 1
        results["lines"].Push(
            Format("FAIL  - {1} wierp een onverwachte fout: {2}", name, testError.Message)
        )
    }
}

AssertEqual(results, label, actual, expected) {
    results["total"] += 1
    if actual = expected {
        results["passed"] += 1
        results["lines"].Push("ok    - " label)
    } else {
        results["lines"].Push(
            Format("FAIL  - {1} (verwacht '{2}', gekregen '{3}')", label, expected, actual)
        )
    }
}

AssertTrue(results, label, condition) {
    AssertEqual(results, label, condition ? 1 : 0, 1)
}

TestReadSchemaVersion(results) {
    AssertEqual(results, "ReadSchemaVersion valt terug op 1 zonder het veld", ReadSchemaVersion(Map()), 1)
    AssertEqual(results, "ReadSchemaVersion leest een numerieke waarde", ReadSchemaVersion(Map("schemaVersion", 3)), 3)
    AssertEqual(
        results,
        "ReadSchemaVersion dwingt een tekstwaarde af naar een getal",
        ReadSchemaVersion(Map("schemaVersion", "4")),
        4
    )
}

TestRejectNewerSchemaVersion(results) {
    threw := false
    try
        RejectNewerSchemaVersion(3, 5, "Test")
    catch
        threw := true
    AssertTrue(results, "RejectNewerSchemaVersion staat een gelijke/oudere versie toe", !threw)

    threw := false
    try
        RejectNewerSchemaVersion(5, 5, "Test")
    catch
        threw := true
    AssertTrue(results, "RejectNewerSchemaVersion staat exact de huidige versie toe", !threw)

    threw := false
    try
        RejectNewerSchemaVersion(6, 5, "Test")
    catch
        threw := true
    AssertTrue(results, "RejectNewerSchemaVersion wijst een nieuwere versie af", threw)
}

TestNormalizeHotstringItemIdempotency(results) {
    raw := Map("Trigger", "xtest", "Replacement", "Testvervanging")
    first := NormalizeHotstringItem(raw)
    AssertTrue(results, "NormalizeHotstringItem kent een Id toe wanneer die ontbreekt", Trim(first["Id"]) != "")
    AssertEqual(
        results,
        "NormalizeHotstringItem gebruikt Origin.Type=custom bij een ontbrekende Origin",
        first["Origin"]["Type"],
        "custom"
    )

    second := NormalizeHotstringItem(first)
    AssertEqual(results, "NormalizeHotstringItem is idempotent voor een genormaliseerd item (Id)", second["Id"], first["Id"])
    AssertEqual(
        results,
        "NormalizeHotstringItem is idempotent voor een genormaliseerd item (Trigger)",
        second["Trigger"],
        first["Trigger"]
    )
    AssertEqual(
        results,
        "NormalizeHotstringItem is idempotent voor een genormaliseerd item (Enabled)",
        second["Enabled"],
        first["Enabled"]
    )

    legacy := Map("Trigger", "xoud", "Replacement", "Oude actie", "ActionType", "execute")
    normalizedLegacy := NormalizeHotstringItem(legacy)
    AssertEqual(
        results,
        "NormalizeHotstringItem schakelt een oude ActionType=execute uit",
        normalizedLegacy["Enabled"],
        false
    )
}

TestAddMissingDefaultHotstringsIdempotency(results) {
    global LocalConfig
    originalConfig := LocalConfig
    LocalConfig := Map(
        "DefaultHotstrings", [
            Map("Trigger", "zt1", "Replacement", "Zelftestvervanging 1"),
            Map("Trigger", "zt2", "Replacement", "Zelftestvervanging 2")
        ]
    )

    try {
        items := []
        firstAdded := AddMissingDefaultHotstrings(items)
        AssertEqual(results, "AddMissingDefaultHotstrings voegt alle ontbrekende standaarditems toe", firstAdded, 2)
        AssertEqual(results, "AddMissingDefaultHotstrings vult de lijst aan tot de verwachte lengte", items.Length, 2)

        secondAdded := AddMissingDefaultHotstrings(items)
        AssertEqual(results, "AddMissingDefaultHotstrings voegt bij een tweede aanroep niets dubbel toe", secondAdded, 0)
        AssertEqual(results, "AddMissingDefaultHotstrings laat de lijstlengte ongewijzigd bij herhaling", items.Length, 2)

        itemsWithExisting := [
            CreateHotstringItem("ZT1", "Eigen vervanging", "", true, DefaultHotstringOptions(), "")
        ]
        addedWithExisting := AddMissingDefaultHotstrings(itemsWithExisting)
        AssertEqual(
            results,
            "AddMissingDefaultHotstrings herkent een bestaande afkorting hoofdletterongevoelig",
            addedWithExisting,
            1
        )
        AssertEqual(
            results,
            "AddMissingDefaultHotstrings overschrijft een bestaande afkorting niet",
            itemsWithExisting[1]["Replacement"],
            "Eigen vervanging"
        )
    } finally {
        LocalConfig := originalConfig
    }
}

TestFixKnownDefaultHotstringTypos(results) {
    untouched := [
        CreateHotstringItem("mvg", "Met vriendelijk groet", "", true, DefaultHotstringOptions(), "")
    ]
    fixedCount := FixKnownDefaultHotstringTypos(untouched)
    AssertEqual(results, "FixKnownDefaultHotstringTypos corrigeert de onaangeraakte standaardtekst", fixedCount, 1)
    AssertEqual(
        results,
        "FixKnownDefaultHotstringTypos zet de tekst om naar de gecorrigeerde waarde",
        untouched[1]["Replacement"],
        "Met vriendelijke groet"
    )

    secondRun := FixKnownDefaultHotstringTypos(untouched)
    AssertEqual(results, "FixKnownDefaultHotstringTypos is idempotent bij een tweede aanroep", secondRun, 0)

    edited := [
        CreateHotstringItem("mvg", "Groetjes", "", true, DefaultHotstringOptions(), "")
    ]
    editedFixedCount := FixKnownDefaultHotstringTypos(edited)
    AssertEqual(results, "FixKnownDefaultHotstringTypos laat een bewuste gebruikersaanpassing ongemoeid", editedFixedCount, 0)
    AssertEqual(
        results,
        "FixKnownDefaultHotstringTypos verandert de aangepaste tekst niet",
        edited[1]["Replacement"],
        "Groetjes"
    )

    alreadyFixed := [
        CreateHotstringItem("mvg", "Met vriendelijke groet", "", true, DefaultHotstringOptions(), "")
    ]
    alreadyFixedCount := FixKnownDefaultHotstringTypos(alreadyFixed)
    AssertEqual(results, "FixKnownDefaultHotstringTypos laat een al door de gebruiker gecorrigeerde tekst ongemoeid", alreadyFixedCount, 0)
}

TestFixKnownDefaultHotstringPrefixTypos(results) {
    withSignature := [
        CreateHotstringItem("mvg", "Met vriendelijk groet,`nJan", "", true, DefaultHotstringOptions(), "")
    ]
    fixedCount := FixKnownDefaultHotstringPrefixTypos(withSignature)
    AssertEqual(results, "FixKnownDefaultHotstringPrefixTypos corrigeert de aanhef vóór een komma en regeleinde", fixedCount, 1)
    AssertEqual(
        results,
        "FixKnownDefaultHotstringPrefixTypos laat de komma, het regeleinde en de naam ongewijzigd",
        withSignature[1]["Replacement"],
        "Met vriendelijke groet,`nJan"
    )

    secondRun := FixKnownDefaultHotstringPrefixTypos(withSignature)
    AssertEqual(results, "FixKnownDefaultHotstringPrefixTypos is idempotent bij een tweede aanroep", secondRun, 0)

    bareText := [
        CreateHotstringItem("mvg", "Met vriendelijk groet", "", true, DefaultHotstringOptions(), "")
    ]
    bareFixedCount := FixKnownDefaultHotstringPrefixTypos(bareText)
    AssertEqual(results, "FixKnownDefaultHotstringPrefixTypos corrigeert ook zonder tekst ná de aanhef", bareFixedCount, 1)
    AssertEqual(
        results,
        "FixKnownDefaultHotstringPrefixTypos geeft exact de gecorrigeerde aanhef terug zonder toevoegingen",
        bareText[1]["Replacement"],
        "Met vriendelijke groet"
    )

    edited := [
        CreateHotstringItem("mvg", "Groetjes,`nJan", "", true, DefaultHotstringOptions(), "")
    ]
    editedFixedCount := FixKnownDefaultHotstringPrefixTypos(edited)
    AssertEqual(results, "FixKnownDefaultHotstringPrefixTypos laat een volledig andere aanhef ongemoeid", editedFixedCount, 0)
    AssertEqual(
        results,
        "FixKnownDefaultHotstringPrefixTypos verandert de andere aanhef niet",
        edited[1]["Replacement"],
        "Groetjes,`nJan"
    )

    alreadyFixed := [
        CreateHotstringItem("mvg", "Met vriendelijke groet,`nJan", "", true, DefaultHotstringOptions(), "")
    ]
    alreadyFixedCount := FixKnownDefaultHotstringPrefixTypos(alreadyFixed)
    AssertEqual(
        results,
        "FixKnownDefaultHotstringPrefixTypos laat een al gecorrigeerde aanhef ongemoeid (geen dubbele 'vriendelijkee')",
        alreadyFixedCount,
        0
    )
}

TestAddMissingDefaultSpeedDialsIdempotency(results) {
    global LocalConfig
    originalConfig := LocalConfig
    LocalConfig := Map(
        "DefaultSpeedDials", [
            Map("Name", "Zelftest Een", "Number", "1111"),
            Map("Name", "Zelftest Twee", "Number", "2222")
        ]
    )

    try {
        entries := []
        firstAdded := AddMissingDefaultSpeedDials(entries)
        AssertEqual(results, "AddMissingDefaultSpeedDials voegt alle ontbrekende standaardnummers toe", firstAdded, 2)

        secondAdded := AddMissingDefaultSpeedDials(entries)
        AssertEqual(results, "AddMissingDefaultSpeedDials voegt bij een tweede aanroep niets dubbel toe", secondAdded, 0)
        AssertEqual(results, "AddMissingDefaultSpeedDials laat de lijstlengte ongewijzigd bij herhaling", entries.Length, 2)

        entriesWithSameNumber := [CreateSpeedDialEntry("Andere naam", "1111", true)]
        addedWithSameNumber := AddMissingDefaultSpeedDials(entriesWithSameNumber)
        AssertEqual(
            results,
            "AddMissingDefaultSpeedDials herkent een bestaand nummer ook onder een andere naam",
            addedWithSameNumber,
            1
        )
    } finally {
        LocalConfig := originalConfig
    }
}

TestCreateSpeedDialEntryDefaults(results) {
    entry := CreateSpeedDialEntry("Testnaam", "0123456789")
    AssertEqual(results, "CreateSpeedDialEntry zet actief standaard op true", entry["actief"], true)

    inactive := CreateSpeedDialEntry("Testnaam", "0123456789", 0)
    AssertEqual(results, "CreateSpeedDialEntry zet actief op false bij een falsy waarde", inactive["actief"], false)
}

; Dekt de testmatrix uit docs/TODO.md ("P2 — Change user-data profile
; selection to build mode") voor de acht stabiliteit x buildvorm-combinaties.
; Stable heeft voorrang; binnen niet-stabiel bepaalt uitsluitend isCompiled,
; nooit het prereleaselabel zelf, of het testprofiel of het devprofiel wordt
; gebruikt (docs/DECISIONS.md D-056).
; Registersleutel per profiel voor sessiecookie en Belactie (D-068/D-075):
; main zonder achtervoegsel, test/dev met hetzelfde achtervoegsel als de
; profielmap onder A_MyDocuments.
TestGetUserRegistryKey(results) {
    AssertEqual(results, "main -> zonder achtervoegsel", GetUserRegistryKey("DocBot", "main"), "HKCU\Software\DocBot")
    AssertEqual(results, "test -> -test", GetUserRegistryKey("DocBot", "test"), "HKCU\Software\DocBot-test")
    AssertEqual(results, "dev -> -dev", GetUserRegistryKey("DocBot", "dev"), "HKCU\Software\DocBot-dev")
}

TestGetUserDataProfile(results) {
    AssertEqual(results, "Stabiel, compiled -> main", GetUserDataProfile("2.3", true), "main")
    AssertEqual(results, "Stabiel, noncompiled -> main", GetUserDataProfile("2.3", false), "main")

    AssertEqual(results, "-dev, compiled -> test", GetUserDataProfile("2.3-dev.7", true), "test")
    AssertEqual(results, "-dev, noncompiled -> dev", GetUserDataProfile("2.3-dev.7", false), "dev")

    AssertEqual(results, "-rc, compiled -> test", GetUserDataProfile("2.3-rc.1", true), "test")
    AssertEqual(results, "-rc, noncompiled -> dev", GetUserDataProfile("2.3-rc.1", false), "dev")

    AssertEqual(
        results,
        "Feature/fixlabel, compiled -> test",
        GetUserDataProfile("2.3-profielselectie-build-vorm.1", true),
        "test"
    )
    AssertEqual(
        results,
        "Feature/fixlabel, noncompiled -> dev",
        GetUserDataProfile("2.3-profielselectie-build-vorm.1", false),
        "dev"
    )
}

; Uitsluitend het kale 4-cijferige interne nummer; DocBot.ahk:4112-4116.
TestNormalizePhoneNumberInternal(results) {
    AssertEqual(results, "NormalizePhoneNumberInternal accepteert een kaal 4-cijferig nummer", NormalizePhoneNumberInternal("1234"), "1234")
    AssertEqual(results, "NormalizePhoneNumberInternal negeert omringende spaties", NormalizePhoneNumberInternal(" 1234 "), "1234")
    AssertEqual(results, "NormalizePhoneNumberInternal wijst een 5-cijferig nummer af", NormalizePhoneNumberInternal("12345"), "")
    AssertEqual(results, "NormalizePhoneNumberInternal wijst een te kort nummer af", NormalizePhoneNumberInternal("123"), "")
    AssertEqual(results, "NormalizePhoneNumberInternal wijst een niet-numeriek nummer af", NormalizePhoneNumberInternal("12a4"), "")
}

; Uitsluitend externe (10-cijferige) NL-nummers, met of zonder landcode;
; DocBot.ahk:4097-4110.
TestNormalizePhoneNumberExternal(results) {
    AssertEqual(
        results,
        "NormalizePhoneNumberExternal accepteert een kaal nationaal NL-nummer",
        NormalizePhoneNumberExternal("0612345678"),
        "0612345678"
    )
    AssertEqual(
        results,
        "NormalizePhoneNumberExternal normaliseert +31 naar de nationale 0-vorm",
        NormalizePhoneNumberExternal("+31612345678"),
        "0612345678"
    )
    AssertEqual(
        results,
        "NormalizePhoneNumberExternal normaliseert 0031 naar de nationale 0-vorm",
        NormalizePhoneNumberExternal("0031612345678"),
        "0612345678"
    )
    AssertEqual(results, "NormalizePhoneNumberExternal wijst een te kort nummer af", NormalizePhoneNumberExternal("061234567"), "")
    AssertEqual(results, "NormalizePhoneNumberExternal wijst een 4-cijferig intern nummer af", NormalizePhoneNumberExternal("1234"), "")
}

; De combinatiefunctie die de klemborddetectie gebruikt: eerst het interne
; 4-cijferige nummer, anders de NL-specifieke externe vorm (+31/0031/0),
; met spaties/streepjes/haakjes genegeerd; DocBot.ahk:4079-4095.
TestNormalizePhoneNumber(results) {
    AssertEqual(results, "NormalizePhoneNumber herkent een kaal 4-cijferig intern nummer", NormalizePhoneNumber("1234"), "1234")
    AssertEqual(
        results,
        "NormalizePhoneNumber negeert spaties/streepjes bij een getypt nationaal nummer",
        NormalizePhoneNumber("06-12 34 56 78"),
        "0612345678"
    )
    AssertEqual(
        results,
        "NormalizePhoneNumber normaliseert een getypt +31-nummer met spaties naar de nationale vorm",
        NormalizePhoneNumber("+31 6 12 34 56 78"),
        "0612345678"
    )
    AssertEqual(
        results,
        "NormalizePhoneNumber normaliseert een kale 0031-vorm naar de nationale vorm",
        NormalizePhoneNumber("0031612345678"),
        "0612345678"
    )
    AssertEqual(results, "NormalizePhoneNumber wijst een te kort nummer af", NormalizePhoneNumber("061234567"), "")
    AssertEqual(results, "NormalizePhoneNumber wijst niet-numerieke invoer af", NormalizePhoneNumber("hallo"), "")
}

; Uitsluitend geldige NL-mobiele (06) nummers voor de SMS-actie, met of
; zonder landcode; DocBot.ahk:4909-4918.
TestNormalizeSmsPhoneNumber(results) {
    AssertEqual(
        results,
        "NormalizeSmsPhoneNumber accepteert een kaal 06-mobiel nummer",
        NormalizeSmsPhoneNumber("0612345678"),
        "0612345678"
    )
    AssertEqual(
        results,
        "NormalizeSmsPhoneNumber normaliseert +31 6... naar de 06-vorm",
        NormalizeSmsPhoneNumber("+31612345678"),
        "0612345678"
    )
    AssertEqual(
        results,
        "NormalizeSmsPhoneNumber normaliseert 0031 6... naar de 06-vorm",
        NormalizeSmsPhoneNumber("0031612345678"),
        "0612345678"
    )
    AssertEqual(results, "NormalizeSmsPhoneNumber wijst een niet-mobiel 05-nummer af", NormalizeSmsPhoneNumber("0512345678"), "")
    AssertEqual(results, "NormalizeSmsPhoneNumber wijst een te kort nummer af", NormalizeSmsPhoneNumber("061234567"), "")
    AssertEqual(results, "NormalizeSmsPhoneNumber wijst lege invoer af", NormalizeSmsPhoneNumber(""), "")
}

; Dekt de opschoonclassificatie achter PruneExpiredDebugLogFile()
; (docs/DECISIONS.md D-062): huidig v2-formaat binnen/buiten de
; bewaartermijn, het bekende pre-v2-legacyformaat (altijd verlopen), en
; inhoud die bij geen enkel bekend patroon past (sinds D-062 ook
; onvoorwaardelijk verlopen in plaats van voor altijd bewaard).
TestClassifyDebugLogChunk(results) {
    cutoff := "20260101000000"

    AssertEqual(results, "ClassifyDebugLogChunk: lege chunk", ClassifyDebugLogChunk("`r`n", cutoff), "leeg")
    AssertEqual(
        results,
        "ClassifyDebugLogChunk: huidig formaat binnen de bewaartermijn",
        ClassifyDebugLogChunk("2026-01-15 09:00:00.000 [i] Test`r`n", cutoff),
        "geldig"
    )
    AssertEqual(
        results,
        "ClassifyDebugLogChunk: huidig formaat ouder dan de bewaartermijn",
        ClassifyDebugLogChunk("2025-12-01 09:00:00.000 [i] Test`r`n", cutoff),
        "verlopen"
    )
    AssertEqual(
        results,
        "ClassifyDebugLogChunk: bekend pre-v2-legacyformaat, altijd verlopen",
        ClassifyDebugLogChunk("09:00:00.000 Test`r`n", cutoff),
        "legacy-verlopen"
    )
    AssertEqual(
        results,
        "ClassifyDebugLogChunk: onherkend formaat, sinds D-062 verlopen",
        ClassifyDebugLogChunk("een willekeurige, niet-geformatteerde regel`r`n", cutoff),
        "onherkend-verlopen"
    )
}

; Herkenning van een genegeerde klembordbron (TeleQ) op procesnaam en
; venstertitel; docs/DECISIONS.md D-072. Gebruikt de echte
; ClipboardIgnoredSources-lijst niet (die is in --selftest nog niet
; geïnitialiseerd), maar een identieke lokale kopie.
TestMatchIgnoredClipboardSource(results) {
    sources := [Map("Name", "TeleQ", "Process", "msedge.exe", "TitlePattern", "i)^TeleQ(\s|$)")]

    AssertEqual(results, "TeleQ als actieve tab naast andere tabs wordt herkend",
        MatchIgnoredClipboardSource(sources, "msedge.exe", "TeleQ en nog 2 andere pagina's - Profiel 1 - Microsoft Edge"), "TeleQ")
    AssertEqual(results, "TeleQ als enige tab wordt herkend",
        MatchIgnoredClipboardSource(sources, "msedge.exe", "TeleQ - Profiel 1 - Microsoft Edge"), "TeleQ")
    AssertEqual(results, "Kale titel TeleQ (app-venster) wordt herkend",
        MatchIgnoredClipboardSource(sources, "msedge.exe", "TeleQ"), "TeleQ")
    AssertEqual(results, "Procesnaam is niet hoofdlettergevoelig",
        MatchIgnoredClipboardSource(sources, "MSEDGE.EXE", "TeleQ - Microsoft Edge"), "TeleQ")
    AssertEqual(results, "Andere actieve Edge-tab wordt niet herkend",
        MatchIgnoredClipboardSource(sources, "msedge.exe", "HiX en nog 2 andere pagina's - Profiel 1 - Microsoft Edge"), "")
    AssertEqual(results, "TeleQ alleen elders in de titel wordt niet herkend",
        MatchIgnoredClipboardSource(sources, "msedge.exe", "Handleiding TeleQ - Microsoft Edge"), "")
    AssertEqual(results, "TeleQ als deel van een langer woord (TeleQueue) wordt niet herkend",
        MatchIgnoredClipboardSource(sources, "msedge.exe", "TeleQueue - Microsoft Edge"), "")
    AssertEqual(results, "TeleQ-titel in een ander proces wordt niet herkend",
        MatchIgnoredClipboardSource(sources, "notepad.exe", "TeleQ - Kladblok"), "")
    AssertEqual(results, "Onbekend voorgrondvenster wordt niet herkend",
        MatchIgnoredClipboardSource(sources, "", ""), "")
}

; Toetsreeksen (docs/DECISIONS.md D-081): één stap omzetten naar
; AutoHotkey-Send-syntaxis en een vaste weergave.
TestParseKeySequenceStep(results) {
    step := ParseKeySequenceStep("Shift+Esc")
    AssertEqual(results, "Shift+Esc wordt +{Escape}", step["Send"], "+{Escape}")
    AssertEqual(results, "Shift+Esc wordt weergegeven als Shift+Esc", step["Display"], "Shift+Esc")

    step := ParseKeySequenceStep("ALT-V")
    AssertEqual(results, "ALT-V (koppelteken, hoofdletters) wordt !{v}", step["Send"], "!{v}")
    AssertEqual(results, "ALT-V wordt weergegeven als Alt+V", step["Display"], "Alt+V")

    step := ParseKeySequenceStep("pijl omlaag")
    AssertEqual(results, "pijl omlaag wordt {Down}", step["Send"], "{Down}")
    AssertEqual(results, "pijl omlaag wordt weergegeven als Pijl omlaag", step["Display"], "Pijl omlaag")

    step := ParseKeySequenceStep("shift + ctrl + f5")
    AssertEqual(results, "Modificatietoetsen krijgen een vaste volgorde", step["Send"], "^+{F5}")
    AssertEqual(results, "Weergave volgt dezelfde vaste volgorde", step["Display"], "Ctrl+Shift+F5")

    step := ParseKeySequenceStep("Wacht 500")
    AssertEqual(results, "Wacht 500 is een pauzestap", step["Type"], "wait")
    AssertEqual(results, "Wacht 500 duurt 500 ms", step["WaitMs"], 500)
    AssertEqual(results, "Pauze 250 ms wordt herkend", ParseKeySequenceStep("pauze 250 ms")["WaitMs"], 250)

    for _, invalid in ["", "Hyper+V", "Alt+", "Alt+Onbekend", "Wacht 0", "Wacht 999999"] {
        threw := false
        try ParseKeySequenceStep(invalid)
        catch
            threw := true
        AssertTrue(results, "Ongeldige stap '" invalid "' wordt geweigerd", threw)
    }
}

TestParseKeySequenceSteps(results) {
    steps := ParseKeySequenceSteps(["Shift+Esc", "", "Pijl omlaag", "Alt+V", "Alt+Q"])
    AssertEqual(results, "Lege regels worden overgeslagen", steps.Length, 4)
    AssertEqual(results, "De volgorde blijft behouden", steps[4]["Send"], "!{q}")

    AssertEqual(
        results,
        "Stapteksten worden naar de vaste weergave omgezet",
        JoinKeySequenceSteps(NormalizeKeySequenceStepTexts(["shift-esc", "omlaag", "alt+v"])),
        "Shift+Esc, Pijl omlaag, Alt+V"
    )
    AssertEqual(
        results,
        "Tekst met regeleinden wordt per regel gesplitst",
        SplitKeySequenceStepsText("Shift+Esc`r`n`r`n  Alt+V  `nAlt+Q").Length,
        3
    )

    message := ""
    try ParseKeySequenceSteps(["Alt+V", "Onzin+Q"])
    catch as stepsError
        message := stepsError.Message
    AssertTrue(results, "Een fout noemt het stapnummer", InStr(message, "Stap 2") = 1)

    threw := false
    try ParseKeySequenceSteps(["Wacht 100"])
    catch
        threw := true
    AssertTrue(results, "Alleen pauzes zonder toetsstap wordt geweigerd", threw)

    tooMany := []
    loop KeySequenceMaxSteps() + 1
        tooMany.Push("Tab")
    threw := false
    try ParseKeySequenceSteps(tooMany)
    catch
        threw := true
    AssertTrue(results, "Meer dan het maximum aantal stappen wordt geweigerd", threw)
}

TestKeySequenceHotkey(results) {
    AssertEqual(results, "!+V wordt !+v", NormalizeKeySequenceHotkey("!+V"), "!+v")
    AssertEqual(results, "+!v en !+v zijn dezelfde sneltoets", NormalizeKeySequenceHotkey("+!v"), "!+v")
    AssertEqual(results, "^F5 blijft ^F5", NormalizeKeySequenceHotkey("^F5"), "^F5")
    AssertEqual(results, "Een combinatie met & is ongeldig", NormalizeKeySequenceHotkey("a & b"), "")
    AssertEqual(results, "Een leeg veld is ongeldig", NormalizeKeySequenceHotkey(""), "")

    AssertEqual(results, "Alt+Shift+V is toegestaan", ValidateKeySequenceHotkey("!+v"), "")
    AssertEqual(results, "Ctrl+F5 is toegestaan", ValidateKeySequenceHotkey("^F5"), "")
    AssertTrue(results, "Shift+V zonder Ctrl of Alt wordt geweigerd", ValidateKeySequenceHotkey("+v") != "")
    AssertTrue(results, "Een losse letter wordt geweigerd", ValidateKeySequenceHotkey("v") != "")
    AssertTrue(results, "Een lege sneltoets wordt geweigerd", ValidateKeySequenceHotkey("") != "")

    AssertEqual(results, "!+v wordt weergegeven als Alt+Shift+V", FormatKeySequenceHotkey("!+v"), "Alt+Shift+V")
    AssertEqual(results, "^Down wordt weergegeven als Ctrl+Pijl omlaag", FormatKeySequenceHotkey("^Down"), "Ctrl+Pijl omlaag")
}

TestNormalizeKeySequenceProcess(results) {
    AssertEqual(results, "Programmanaam wordt kleine letters", NormalizeKeySequenceProcess("  WINWORD.EXE "), "winword.exe")
    AssertEqual(results, "Een pad is geen programmanaam", NormalizeKeySequenceProcess("C:\Program Files\x.exe"), "")
    AssertEqual(results, "Een naam zonder .exe is ongeldig", NormalizeKeySequenceProcess("HiX"), "")
    AssertEqual(results, "Een lege naam is ongeldig", NormalizeKeySequenceProcess(""), "")
}

TestNormalizeKeySequenceItem(results) {
    item := NormalizeKeySequenceItem(Map(
        "Id", "toetsreeks-test",
        "Name", " Volgend stuk ",
        "Hotkey", "+!V",
        "AppProcess", "Voorbeeld.EXE",
        "Steps", ["Shift+Esc", "", "Alt+V"],
        "StepDelayMs", 999999
    ))
    AssertEqual(results, "Naam wordt getrimd", item["Name"], "Volgend stuk")
    AssertEqual(results, "Enabled is standaard aan", item["Enabled"], true)
    AssertEqual(results, "Sneltoets krijgt de vaste schrijfwijze", item["Hotkey"], "!+v")
    AssertEqual(results, "Programmanaam wordt genormaliseerd", item["AppProcess"], "voorbeeld.exe")
    AssertEqual(results, "Lege stappen vallen weg", item["Steps"].Length, 2)
    AssertEqual(results, "Pauze wordt begrensd tot het maximum", item["StepDelayMs"], KeySequenceMaxStepDelayMs())
    AssertEqual(results, "Een geldig item heeft geen probleem", GetKeySequenceItemProblem(item), "")

    again := NormalizeKeySequenceItem(item)
    AssertEqual(results, "Normaliseren is idempotent (sneltoets)", again["Hotkey"], item["Hotkey"])
    AssertEqual(results, "Normaliseren is idempotent (Id)", again["Id"], item["Id"])

    empty := NormalizeKeySequenceItem(Map())
    AssertTrue(results, "Een leeg item krijgt een Id", empty["Id"] != "")
    AssertEqual(results, "Een leeg item krijgt de standaardpauze", empty["StepDelayMs"], KeySequenceDefaultStepDelayMs())
    AssertTrue(results, "Een leeg item is ongeldig", GetKeySequenceItemProblem(empty) != "")

    noApp := NormalizeKeySequenceItem(Map("Name", "x", "Hotkey", "!+v", "Steps", ["Alt+V"]))
    AssertTrue(results, "Een item zonder applicatie is ongeldig", GetKeySequenceItemProblem(noApp) != "")
}

TestParseKeySequenceLibraryDocument(results) {
    document := Map(
        "schemaVersion", 1,
        "packages", [Map(
            "id", "voorbeeld",
            "name", "Voorbeeld",
            "items", [Map(
                "id", "voorbeeld-0001",
                "name", "Volgend stuk",
                "steps", ["shift-esc", "omlaag"],
                "hotkey", "+!V",
                "app", "Voorbeeld.exe"
            ), Map(
                "id", "voorbeeld-0002",
                "name", "Zonder modificatie",
                "steps", ["Tab"],
                "hotkey", "v"
            )]
        )]
    )
    packages := ParseKeySequenceLibraryDocument(document, 1)
    AssertEqual(results, "Bibliotheek levert één pakket", packages.Length, 1)
    first := packages[1]["Items"][1]
    AssertEqual(results, "Bibliotheekstappen krijgen de vaste weergave", JoinKeySequenceSteps(first["Steps"]), "Shift+Esc, Pijl omlaag")
    AssertEqual(results, "Voorgestelde sneltoets wordt genormaliseerd", first["Hotkey"], "!+v")
    AssertEqual(results, "Voorgestelde applicatie wordt genormaliseerd", first["AppProcess"], "voorbeeld.exe")
    AssertEqual(results, "Een ongeldige voorgestelde sneltoets vervalt", packages[1]["Items"][2]["Hotkey"], "")

    threw := false
    try ParseKeySequenceLibraryDocument(Map("schemaVersion", 2, "packages", []), 1)
    catch
        threw := true
    AssertTrue(results, "Een nieuwere bibliotheekversie wordt geweigerd", threw)

    invalidDocument := Map(
        "packages", [Map("id", "p", "name", "P", "items", [Map("id", "i", "name", "I", "steps", ["Onzin+X"])])]
    )
    threw := false
    try ParseKeySequenceLibraryDocument(invalidDocument, 1)
    catch
        threw := true
    AssertTrue(results, "Een bibliotheekitem met een ongeldige stap wordt geweigerd", threw)
}
