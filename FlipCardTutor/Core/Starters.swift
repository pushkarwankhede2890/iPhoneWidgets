import Foundation

/// Built-in words, five for each level. Used when there is no AI key or the AI cannot be reached.
enum Starters {
    static let levels: [[Card]] = stride(from: 0, to: cards.count, by: Tutor.perDay).map {
        Array(cards[$0..<min($0 + Tutor.perDay, cards.count)])
    }

    private static let cards: [Card] = list.split(separator: "\n").map { line in
        let f = line.split(separator: "|").map(String.init)
        return Card(word: f[0], say: f[1], meaning: f[2], hindi: f[3], example: f[4], synonyms: f[5].components(separatedBy: ", "))
    }

    /// word | how to say it | meaning | Hindi | example | synonyms
    private static let list = """
    Repair|rih-PAIR|To fix something broken|मरम्मत करना|He will repair my phone by Friday.|fix, mend
    Invite|in-VYTE|To ask someone to come|आमंत्रित करना|Let’s invite them for dinner.|ask, welcome
    Quiet|KWY-uht|With very little noise|शांत|Find a quiet place to take the call.|silent, calm
    Choose|CHOOZ|To pick the one you want|चुनना|You can choose any seat you like.|pick, select
    Proud|PROWD|Pleased with what someone did|गर्व महसूस करने वाला|I’m so proud of you for trying.|pleased, satisfied
    Polite|puh-LYTE|Showing good manners|विनम्र|She was polite even when upset.|courteous, respectful
    Delay|dih-LAY|To make something late|देर करना|Rain may delay our flight.|postpone, hold up
    Improve|im-PROOV|To get better, or make better|सुधारना|My English will improve with practice.|enhance, get better
    Avoid|uh-VOYD|To stay away from something|से बचना|I avoid coffee after 5 PM.|dodge, keep away from
    Curious|KYOOR-ee-uhs|Wanting to know more|जिज्ञासु|I’m curious, how did you do it?|interested, inquisitive
    Confident|KON-fih-duhnt|Sure of yourself|आत्मविश्वासी|You sounded confident in the meeting.|self-assured, certain
    Convince|kuhn-VINSS|To make someone believe or agree|यकीन दिलाना|It took me an hour to convince him.|persuade, win over
    Reliable|rih-LY-uh-buhl|Able to be trusted|भरोसेमंद|We need a reliable internet connection.|dependable, trustworthy
    Hesitate|HEZ-ih-tayt|To pause because you are unsure|हिचकिचाना|Don’t hesitate to call me.|pause, waver
    Suggest|suhg-JEST|To offer an idea|सुझाव देना|Can you suggest a good restaurant?|propose, recommend
    Clarify|KLAIR-ih-fy|To make something clearer|स्पष्ट करना|Could you clarify the last point?|explain, spell out
    Priority|pry-OR-ih-tee|The thing that must come first|प्राथमिकता|Finishing this report is my priority.|main concern, first thing
    Efficient|ih-FISH-uhnt|Working well without waste|कुशल|The new process is far more efficient.|productive, effective
    Grateful|GRAYT-fuhl|Feeling thankful|आभारी|I’m grateful for your help today.|thankful, appreciative
    Overwhelmed|oh-ver-WELMD|Having too much to handle|काम के बोझ से परेशान|I felt overwhelmed in my first week.|overloaded, swamped
    Negotiate|nih-GOH-shee-ayt|To talk until both sides agree|समझौते की बातचीत करना|You can negotiate your salary.|bargain, discuss terms
    Reluctant|rih-LUK-tuhnt|Not really wanting to do it|अनिच्छुक|He was reluctant to share the news.|unwilling, hesitant
    Adapt|uh-DAPT|To change to suit something new|अनुकूल बनना|It takes time to adapt to a new city.|adjust, get used to
    Acknowledge|ak-NOL-ij|To accept that something is true|स्वीकार करना|Let me first acknowledge my mistake.|admit, recognise
    Consistent|kuhn-SIS-tuhnt|Staying the same over time|एक-समान, नियमित|Consistent practice beats long study.|steady, regular
    Meticulous|muh-TIK-yuh-luhs|Very careful about small details|बहुत बारीकी से काम करने वाला|She is meticulous about checking bills.|thorough, precise, careful
    Articulate|ar-TIK-yuh-luht|Able to express ideas clearly|स्पष्ट बोलने वाला|He is articulate, even under pressure.|eloquent, well-spoken
    Resilient|rih-ZIL-yuhnt|Quick to recover from difficulty|मुश्किल से जल्दी उबरने वाला|Small businesses had to be resilient.|tough, hardy
    Candid|KAN-did|Honest and direct|बेबाक|Thank you for your candid feedback.|frank, open, honest
    Concise|kuhn-SYSS|Short but clear|संक्षिप्त|Please keep your email concise.|brief, to the point
    Pragmatic|prag-MAT-ik|Practical, not idealistic|व्यावहारिक|We need a pragmatic answer by Monday.|practical, realistic, sensible
    Leverage|LEV-er-ij|To use something to full advantage|लाभ उठाना|Let’s leverage our existing contacts.|exploit, make use of
    Ambiguous|am-BIG-yoo-uhs|Having more than one meaning|अस्पष्ट|His reply was ambiguous, so I asked again.|unclear, vague
    Mitigate|MIT-ih-gayt|To make something less harmful|प्रभाव कम करना|A backup plan will mitigate the risk.|reduce, lessen, ease
    Compelling|kuhm-PEL-ing|Very convincing or interesting|प्रभावशाली|She made a compelling case for change.|convincing, powerful
    Nuance|NOO-ahnss|A small but important difference|सूक्ष्म अंतर|The summary missed the nuance.|subtlety, shade
    Tenacious|tuh-NAY-shuhs|Refusing to give up|दृढ़, हार न मानने वाला|You have to be tenacious in sales.|persistent, determined
    Scrutinise|SKROO-tuh-nyze|To examine very closely|बारीकी से जाँचना|Auditors will scrutinise every expense.|inspect, examine
    Eloquent|EL-uh-kwuhnt|Speaking clearly and movingly|वाक्पटु|Her eloquent speech moved everyone.|expressive, fluent
    Inadvertently|in-uhd-VUR-tuhnt-lee|By mistake, without meaning to|अनजाने में|I inadvertently deleted your message.|accidentally, unintentionally
    Exacerbate|ig-ZASS-er-bayt|To make a problem worse|और बिगाड़ना|Shouting will only exacerbate things.|worsen, aggravate
    Ubiquitous|yoo-BIK-wih-tuhs|Found everywhere|सर्वव्यापी|Smartphones are ubiquitous now.|universal, widespread
    Astute|uh-STOOT|Quick to judge a situation well|चतुर, समझदार|That was an astute business decision.|shrewd, sharp, clever
    Contentious|kuhn-TEN-shuhs|Likely to cause an argument|विवादास्पद|Pay is always a contentious topic.|controversial, disputed
    Juxtapose|JUK-stuh-pohz|To put side by side to compare|तुलना के लिए साथ रखना|The photos juxtapose old and new Delhi.|contrast, set side by side
    Perspicacious|pur-spih-KAY-shuhs|Quick to notice and understand|तीक्ष्ण समझ वाला|A perspicacious editor spotted the flaw.|insightful, perceptive
    Equanimity|ek-wuh-NIM-ih-tee|Calmness in a hard situation|समभाव, धैर्य|She took the bad news with equanimity.|composure, calm
    Obfuscate|OB-fuh-skayt|To make hard to understand|जानबूझकर उलझाना|Don’t obfuscate the facts with jargon.|confuse, obscure
    Magnanimous|mag-NAN-ih-muhs|Generous, even to a rival|उदार, बड़े दिल वाला|He was magnanimous in victory.|generous, big-hearted
    Quintessential|kwin-tuh-SEN-shuhl|The most perfect example|आदर्श उदाहरण|Poha is the quintessential Indore breakfast.|classic, ideal
    """
}
