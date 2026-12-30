import Foundation

// MARK: - Settings ------------------------------------------------------------

/// Default library location. Change it in the app with the gear menu › Choose Library…
let defaultLibraryPath = "/Volumes/X9 Pro/Photos Library.photoslibrary"

/// Your rule: adding "X - Something" removes a bare "X".
let stripUmbrellas = true
/// Umbrellas that are never auto-removed.
let keepUmbrellas: Set<String> = ["Pro Pics"]
/// Sections shown first (after Recent). The rest follow alphabetically.
let pinnedSections = ["Sports", "Other"]
/// Seconds between checks of Photos' selection.
let pollSeconds: Double = 1.0
/// Seconds between full metadata reads while the selected Photos IDs remain unchanged.
let idleFullReadSeconds: Double = 4.0
/// How many tags the Recent row remembers.
let recentLimit = 10

/// Backup list, used only if the library database can't be read.
let fallbackKeywords: [String] = [
    "9/11", "AI Generated", "Album Art (Music/Book/Movie/TV Show)", "Anxiety", "Apple", "BRHS", "BYU", "Books",
    "Challenge Coins", "Charlie Kirk", "Church", "Church - Christofferson", "Church - Elder Bednar",
    "Church - Elder Eyring", "Church - Elder Holland", "Church - Elder Kearon", "Church - Elder Rasband",
    "Church - Elder Stevenson", "Church - Elder Uchtdorf", "Church - Jesus Christ", "Church - President Benson",
    "Church - President Hinckley", "Church - President Monson", "Church - President Nelson",
    "Church - President Oaks", "Church - Temples", "Cosmo", "Drone", "Family Pics - Saved Extended Family Photos",
    "Funny", "Funny - AI Music", "Funny - Bloopers", "Funny - Fails", "Funny - Fart", "Funny - Impressions",
    "Funny - In Sync", "Funny - Movie / TV Clip", "Funny - News Clips", "Funny - Skits", "Gender", "Generational",
    "Holiday - Birthday", "Holiday - Christmas", "Holiday - Easter", "Holiday - Father's Day", "Holiday - Halloween",
    "Holiday - Independence Day", "Holiday - Labor Day", "Holiday - MLK Day", "Holiday - Memorial Day",
    "Holiday - Mother's Day", "Holiday - New Years Day", "Holiday - Pioneer Day", "Holiday - Presidents Day",
    "Holiday - Thanksgiving", "Holiday - Valentine's Day", "Holiday - Veteran's Day", "Informational Images",
    "Journal Entry", "Life Advice", "Meme (Picture with Words)", "Military", "Motivational", "Movie Promo / Info",
    "Music", "Music - Cool Use of a Song", "Music - Dancing", "Music - Guitar", "Music - Music Video",
    "Music - Performance", "Music - Piano", "Music - Reaction / Feeling", "Music - Remixing / DJ Work",
    "Music - Singing", "Music - Top Hits", "My Selections", "Neat / Cool / Awesome / Fun", "News", "Nikon",
    "Nostalgia", "Older Pictures of Mine", "Patriotic", "Photography - All Things", "Photoshop Tips", "Police",
    "Politics", "Pro Pics", "Pro Pics - Animals", "Pro Pics - Baptism Photos", "Pro Pics - Bridals",
    "Pro Pics - Class Royalty", "Pro Pics - Dance Pictures", "Pro Pics - Department Pictures", "Pro Pics - Drone",
    "Pro Pics - Emergency Vehicles", "Pro Pics - Family Pictures", "Pro Pics - Fighter Jets",
    "Pro Pics - Landscapes", "Pro Pics - Nature", "Pro Pics - Parade", "Pro Pics - Portraits",
    "Pro Pics - Senior Pictures", "Pro Pics - Temple Photography", "Pro Pics - Weddings", "Products / Shopping",
    "Quote", "Race / Racism", "Recipes / Food", "Saved Photo", "Saved Video", "Sorenson / Estrada", "South Summit",
    "Sports - Baseball", "Sports - Basketball - Men's", "Sports - Basketball - Women's", "Sports - Cheerleading",
    "Sports - Cheerleading / Dance", "Sports - Dance", "Sports - Football", "Sports - Golf", "Sports - Lacrosse",
    "Sports - Rodeo", "Sports - Soccer - Men's", "Sports - Soccer - Women's", "Sports - Softball",
    "Sports - Swimming", "Sports - Tennis", "Sports - Track and Field", "Sports - Volleyball - Men's",
    "Sports - Volleyball - Women's", "Sports - Wrestling", "Text Threads - Family", "Text Threads - Photography",
    "Text Threads - Work", "Travel Inspiration", "Twisted Sugar", "Utah Jazz", "Utes", "Wallpaper",
]