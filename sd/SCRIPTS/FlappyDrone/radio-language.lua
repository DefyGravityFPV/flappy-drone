local aliases = {
    en = "en", eng = "en",
    es = "es", spa = "es",
    fr = "fr", fra = "fr", fre = "fr",
    de = "de", deu = "de", ger = "de",
    it = "it", ita = "it",
    pt = "pt_br", por = "pt_br",
    nl = "nl", nld = "nl", dut = "nl",
    pl = "pl", pol = "pl",
    cs = "cs", cz = "cs", ces = "cs", cze = "cs",
    sk = "sk", slk = "sk", slo = "sk",
    sv = "sv", se = "sv", swe = "sv",
    fi = "fi", fin = "fi",
    da = "da", dk = "da", dan = "da",
    hu = "hu", hun = "hu",
    ro = "ro", ron = "ro", rum = "ro",
    ru = "ru", rus = "ru",
    uk = "uk", ua = "uk", ukr = "uk",
    tr = "tr", tur = "tr",
    id = "id", ["in"] = "id", ind = "id",
    vi = "vi", vie = "vi",
    th = "th", tha = "th",
    hi = "hi", hin = "hi",
    ar = "ar", ara = "ar",
    he = "he", iw = "he", heb = "he",
    ja = "ja", jp = "ja", jpn = "ja",
    ko = "ko", kr = "ko", kor = "ko",
    cn = "zh_cn", chs = "zh_cn",
    tw = "zh_tw", cht = "zh_tw",
}

local function normalize(value)
    if type(value) ~= "string" then return end
    local code = string.match(value, "^%s*(.-)%s*$")
    code = string.gsub(string.lower(code), "%-", "_")
    if not string.match(code, "^[a-z][a-z0-9_]*$") or string.find(code, "__", 1, true)
        or string.sub(code, -1) == "_" then return end

    local language, subtag = string.match(code, "^([a-z]+)_([^_]+)")
    language = language or code
    if language == "zh" or language == "zho" or language == "chi" then
        return (subtag == "hant" or subtag == "tw" or subtag == "hk" or subtag == "mo") and "zh_tw" or "zh_cn"
    end
    return aliases[language]
end

local function detect(getSettings)
    if type(getSettings) ~= "function" then return "en" end
    local ok, settings = pcall(getSettings)
    if not ok or type(settings) ~= "table" then return "en" end
    local menu = settings.language
    -- EdgeTX menu and voice languages are independent. Use the voice pack
    -- only when the radio omitted its menu preference.
    if type(menu) == "string" and not string.match(menu, "^%s*$") then
        return normalize(menu) or "en"
    end
    return normalize(settings.voice) or "en"
end

return { detect = detect, normalize = normalize }
