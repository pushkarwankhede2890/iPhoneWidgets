import Foundation

/// Built-in words, five for each level, from medium (B2) to difficult (C2). Used when there is no AI key or the AI cannot be reached.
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
    Alleviate|uh-LEE-vee-ayt|To make pain or a problem lighter|राहत देना, कम करना|This balm will alleviate the pain.|ease, relieve, lessen
    Fastidious|fa-STID-ee-uhs|Very hard to please about details|हर बारीकी पर अड़ने वाला|He is fastidious about his desk.|fussy, particular
    Vindicate|VIN-dih-kayt|To prove that someone was right|सही साबित करना|The results vindicate our decision.|justify, clear
    Complacent|kuhm-PLAY-suhnt|Too satisfied to keep trying|आत्मसंतुष्ट|We can’t get complacent after one win.|smug, self-satisfied
    Precarious|prih-KAIR-ee-uhs|Not safe, likely to go wrong|डाँवाडोल, अनिश्चित|His job is in a precarious position.|unstable, shaky, risky
    Corroborate|kuh-ROB-uh-rayt|To support a claim with proof|पुष्टि करना|Two witnesses corroborate her story.|confirm, back up
    Conundrum|kuh-NUN-druhm|A confusing, difficult problem|पेचीदा समस्या|Where to invest is a real conundrum.|puzzle, dilemma
    Impeccable|im-PEK-uh-buhl|Without any fault|त्रुटिहीन, बेदाग|Her timing was impeccable.|flawless, perfect
    Placate|PLAY-kayt|To make an angry person calm|मनाना, शांत करना|A refund may placate the customer.|soothe, appease, pacify
    Volatile|VOL-uh-tyle|Likely to change suddenly|अस्थिर|The stock market is volatile this week.|unstable, changeable
    Capitulate|kuh-PICH-uh-layt|To stop resisting and give in|हार मान लेना|They won’t capitulate on the price.|surrender, give in, yield
    Superfluous|soo-PUR-floo-uhs|More than is needed|अनावश्यक, फ़ालतू|Please cut every superfluous slide.|unnecessary, excess
    Disparage|dih-SPAIR-ij|To speak of as having little worth|नीचा दिखाना|Never disparage a former employer.|belittle, run down
    Insidious|in-SID-ee-uhs|Harmful in a slow, hidden way|चुपचाप नुकसान करने वाला|Debt can be an insidious trap.|stealthy, sneaky
    Taciturn|TASS-ih-turn|Saying very little|अल्पभाषी, कम बोलने वाला|My uncle is taciturn until tea arrives.|reserved, quiet
    Ameliorate|uh-MEEL-yuh-rayt|To make a bad situation better|हालत सुधारना|A flyover may ameliorate the traffic.|improve, ease
    Recalcitrant|rih-KAL-sih-truhnt|Stubbornly refusing to obey|ज़िद्दी, अड़ियल|Even recalcitrant clients paid on time.|defiant, stubborn
    Ephemeral|ih-FEM-er-uhl|Lasting a very short time|क्षणिक|Online fame is often ephemeral.|fleeting, short-lived
    Equivocate|ih-KWIV-uh-kayt|To avoid giving a clear answer|गोलमोल बात करना|Don’t equivocate, just say yes or no.|hedge, dodge
    Sagacious|suh-GAY-shuhs|Wise, with good judgement|दूरदर्शी, बुद्धिमान|My grandmother gave sagacious advice.|wise, shrewd
    Garrulous|GAIR-uh-luhs|Talking too much about small things|बातूनी|Our garrulous driver never stopped.|talkative, chatty
    Vociferous|voh-SIF-er-uhs|Loud and forceful in opinion|ज़ोर-शोर से बोलने वाला|He is a vociferous critic of the plan.|outspoken, loud
    Intransigent|in-TRAN-sih-juhnt|Refusing to change your position|समझौता न करने वाला|The union stayed intransigent on pay.|unyielding, inflexible
    Pernicious|per-NISH-uhs|Very harmful, often unnoticed|घातक, हानिकारक|Gossip has a pernicious effect on teams.|harmful, damaging
    Capricious|kuh-PRISH-uhs|Changing mood or mind suddenly|मनमौजी|The weather in the hills is capricious.|fickle, erratic
    Perspicacious|pur-spih-KAY-shuhs|Quick to notice and understand|तीक्ष्ण समझ वाला|A perspicacious editor spotted the flaw.|insightful, perceptive
    Equanimity|ek-wuh-NIM-ih-tee|Calmness in a hard situation|समभाव, धैर्य|She took the bad news with equanimity.|composure, calm
    Obfuscate|OB-fuh-skayt|To make hard to understand|जानबूझकर उलझाना|Don’t obfuscate the facts with jargon.|confuse, obscure
    Magnanimous|mag-NAN-ih-muhs|Generous, even to a rival|उदार, बड़े दिल वाला|He was magnanimous in victory.|generous, big-hearted
    Quintessential|kwin-tuh-SEN-shuhl|The most perfect example|आदर्श उदाहरण|Poha is the quintessential Indore breakfast.|classic, ideal
    """
}
