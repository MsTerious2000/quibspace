/// Localized strings, theme specs, lexicon, and genre contexts for
/// [QuibAiEngine], so SQripture AI Insights match the active Bible version's
/// language completely offline.
library;

class SQriptureInsightLabels {
  const SQriptureInsightLabels({
    required this.badge,
    required this.copiedSnackbar,
    required this.copyTooltip,
    required this.explanationHeader,
    required this.wordStudyHeader,
    required this.reflectionHeader,
    required this.prayerHeader,
    required this.relatedHeader,
    required this.shareSubtitle,
    required this.shareThemes,
    required this.shareContext,
    required this.shareExplanation,
    required this.shareKeyTerms,
    required this.shareReflection,
    required this.sharePrayer,
  });

  final String badge;
  final String copiedSnackbar;
  final String copyTooltip;
  final String explanationHeader;
  final String wordStudyHeader;
  final String reflectionHeader;
  final String prayerHeader;
  final String relatedHeader;
  final String shareSubtitle;
  final String shareThemes;
  final String shareContext;
  final String shareExplanation;
  final String shareKeyTerms;
  final String shareReflection;
  final String sharePrayer;
}

class AiThemeSpec {
  const AiThemeSpec({
    required this.name,
    required this.keywords,
    required this.summary,
    required this.question,
    required this.prayerLine,
  });

  final String name;
  final List<String> keywords;
  final String summary;
  final String question;
  final String prayerLine;
}

class AiLocalePack {
  const AiLocalePack({
    required this.code,
    required this.labels,
    required this.themes,
    required this.lexicon,
    required this.conclusionMarkers,
    required this.reasonMarkers,
    required this.contrastMarkers,
    required this.cueConclusion,
    required this.cueReason,
    required this.cueContrast,
    required this.cueQuestion,
    required this.cuePrevVerse,
    required this.explainLead,
    required this.explainSecondary,
    required this.explainTerms,
    required this.andWord,
    required this.reflectionExtra,
    required this.prayerBuilder,
    required this.genreContextBuilder,
    required this.fallbackThemeIndices,
  });

  final String code;
  final SQriptureInsightLabels labels;
  final List<AiThemeSpec> themes;
  final Map<String, String> lexicon;
  final List<String> conclusionMarkers;
  final List<String> reasonMarkers;
  final List<String> contrastMarkers;
  final String cueConclusion;
  final String cueReason;
  final String cueContrast;
  final String cueQuestion;
  final String Function(int prevVerseNumber) cuePrevVerse;
  final String Function(String bookName, int chapterNumber, String summary)
      explainLead;
  final String Function(String secondaryTheme) explainSecondary;
  final String Function(String joinedTerms) explainTerms;
  final String andWord;
  final String reflectionExtra;
  final String Function(
    String reference,
    String primaryLine,
    String? secondaryLine,
  )
      prayerBuilder;
  final String Function(int index, String name, bool standardCanon)
      genreContextBuilder;
  final List<int> fallbackThemeIndices;
}

AiLocalePack aiLocaleFor(String languageCode) {
  final code = languageCode.toLowerCase();
  return switch (code) {
    'ceb' => _cebPack,
    'tl' => _tlPack,
    'es' => _esPack,
    'pt' => _ptPack,
    _ => _enPack,
  };
}

// ---------------------------------------------------------------------------
// ENGLISH (en)
// ---------------------------------------------------------------------------
final AiLocalePack _enPack = AiLocalePack(
  code: 'en',
  labels: const SQriptureInsightLabels(
    badge: 'AI INSIGHT',
    copiedSnackbar: 'Copied insight to clipboard',
    copyTooltip: 'Copy insight',
    explanationHeader: 'EXPLANATION & CONTEXT',
    wordStudyHeader: 'KEY WORD STUDY',
    reflectionHeader: 'REFLECTION QUESTIONS',
    prayerHeader: 'PRAYER STARTER',
    relatedHeader: 'RELATED PASSAGES',
    shareSubtitle: 'Offline Insight',
    shareThemes: 'Themes',
    shareContext: 'Context',
    shareExplanation: 'Explanation',
    shareKeyTerms: 'Key Terms',
    shareReflection: 'Reflection Questions',
    sharePrayer: 'Prayer',
  ),
  themes: const [
    AiThemeSpec(
      name: 'Faith & Trust',
      keywords: [
        'faith', 'believe', 'trust', 'hope', 'assurance', 'faithful',
        'confidence', 'rely', 'depend', 'commit', 'promised', 'promise',
      ],
      summary: 'calls attention to trusting God beyond what is immediately visible',
      question:
          'Where in your life right now are you being invited to trust rather than control the outcome?',
      prayerLine: 'strengthen my trust when the path ahead feels uncertain',
    ),
    AiThemeSpec(
      name: 'Love & Compassion',
      keywords: [
        'love', 'loved', 'charity', 'kindness', 'kind', 'compassion',
        'mercy', 'merciful', 'gentle', 'brother', 'neighbor', 'neighbour',
        'tender', 'heart', 'beloved',
      ],
      summary: 'highlights active, self-giving love and compassion toward others',
      question:
          'Who is one person you can show practical kindness or patience to this week?',
      prayerLine: 'teach me to love others with patience, honesty, and care',
    ),
    AiThemeSpec(
      name: 'Peace & Comfort',
      keywords: [
        'peace', 'rest', 'comfort', 'still', 'quiet', 'calm', 'refuge',
        'shelter', 'anxious', 'anxiety', 'trouble', 'troubled', 'weary',
        'burden', 'shepherd', 'weep', 'tears',
      ],
      summary: 'offers steadiness and refuge in seasons of stress, grief, or uncertainty',
      question:
          'What burden or worry are you carrying today that you can intentionally lay down for a moment of rest?',
      prayerLine: 'replace my restlessness with Your steady peace',
    ),
    AiThemeSpec(
      name: 'Wisdom & Guidance',
      keywords: [
        'wisdom', 'wise', 'understanding', 'knowledge', 'counsel', 'discern',
        'path', 'way', 'light', 'lamp', 'guide', 'direct', 'steps', 'truth',
        'teach', 'learn', 'instruction', 'prudence',
      ],
      summary: 'points toward thoughtful discernment and walking in clarity rather than haste',
      question:
          'What decision ahead of you would benefit from slowing down and seeking wisdom before acting?',
      prayerLine: 'give me clear discernment to choose what is wise and true',
    ),
    AiThemeSpec(
      name: 'Strength & Courage',
      keywords: [
        'strength', 'strong', 'courage', 'fear', 'afraid', 'dismayed',
        'endure', 'endurance', 'persevere', 'stand', 'firm', 'mighty',
        'rock', 'fortress', 'shield', 'power', 'overcome', 'victory',
      ],
      summary: 'encourages resilience and steady courage in the face of opposition or fatigue',
      question:
          'What challenge is tempting you to shrink back, and what would one courageous step look like?',
      prayerLine: 'renew my strength and help me stand firm with courage',
    ),
    AiThemeSpec(
      name: 'Forgiveness & Grace',
      keywords: [
        'forgive', 'forgiven', 'forgiveness', 'grace', 'pardon', 'mercy',
        'sin', 'sins', 'transgression', 'cleanse', 'wash', 'restore',
        'repent', 'confess', 'redemption', 'redeem', 'blotted',
      ],
      summary: 'emphasizes unearned grace, honest confession, and the freedom of releasing resentment',
      question:
          'Is there a grudge against yourself or someone else that you are ready to begin releasing?',
      prayerLine: 'help me receive grace honestly and extend forgiveness freely',
    ),
    AiThemeSpec(
      name: 'Prayer & Praise',
      keywords: [
        'pray', 'prayer', 'praise', 'sing', 'worship', 'thanks', 'thanksgiving',
        'thankful', 'glory', 'glorify', 'bless', 'blessed', 'cry', 'ask',
        'seek', 'knock', 'call', 'hallelujah', 'rejoice', 'joy',
      ],
      summary: 'models turning ordinary moments into conversation, gratitude, and worship',
      question:
          'What is one concrete thing you can thank God for today before asking for anything new?',
      prayerLine: 'keep my heart attentive, grateful, and quick to pray',
    ),
    AiThemeSpec(
      name: 'Justice & Integrity',
      keywords: [
        'justice', 'just', 'righteous', 'righteousness', 'upright', 'honest',
        'truth', 'poor', 'oppressed', 'widow', 'fatherless', 'defend',
        'judge', 'judgment', 'law', 'command', 'commandment', 'obey',
      ],
      summary: 'connects inner integrity with fairness, honesty, and care for the vulnerable',
      question:
          'Where do your words and actions need to line up more closely with what you know is right?',
      prayerLine: 'shape my character toward honesty, humility, and fairness',
    ),
    AiThemeSpec(
      name: 'Humility & Service',
      keywords: [
        'humble', 'humility', 'serve', 'servant', 'meek', 'lowly', 'proud',
        'pride', 'least', 'give', 'generous', 'gift', 'help', 'bear', 'work',
      ],
      summary: 'reminds us that lasting greatness is found in humble, quiet service',
      question:
          'What small act of service can you do quietly today without seeking credit?',
      prayerLine: 'keep me humble and willing to serve where there is a need',
    ),
    AiThemeSpec(
      name: 'Salvation & New Life',
      keywords: [
        'salvation', 'save', 'saved', 'saviour', 'savior', 'eternal', 'life',
        'cross', 'blood', 'resurrection', 'raised', 'born', 'new', 'spirit',
        'heaven', 'kingdom', 'covenant', 'christ', 'jesus', 'messiah',
      ],
      summary: 'centers on renewal, deliverance, and the promise of new life',
      question:
          'How does remembering the promise of renewal change the way you view your current season?',
      prayerLine: 'remind me daily of the hope and new life promised in this passage',
    ),
    AiThemeSpec(
      name: 'Creation & Provision',
      keywords: [
        'earth', 'heaven', 'heavens', 'sky', 'sun', 'moon', 'stars', 'sea',
        'water', 'bread', 'food', 'harvest', 'seed', 'fruit', 'plant',
        'field', 'made', 'created', 'creator', 'provide', 'daily',
      ],
      summary: 'draws attention to God’s creativity, order, and daily provision',
      question:
          'Where can you notice a small sign of provision or beauty in your everyday routine today?',
      prayerLine: 'open my eyes to recognize Your provision in small, ordinary things',
    ),
  ],
  lexicon: const {
    'grace': 'Unmerited favor or kindness given freely rather than earned.',
    'mercy': 'Compassionate restraint and active help shown to someone in need or fault.',
    'peace': 'Shalom — wholeness, harmony, and steady well-being, not merely the absence of conflict.',
    'righteousness': 'Living in right relationship with God and acting justly toward others.',
    'covenant': 'A solemn, binding relationship built on faithfulness and shared promises.',
    'faith': 'Active trust and loyal confidence, expressed through how one lives.',
    'hope': 'Confident expectation rooted in promise, not wishful thinking.',
    'wisdom': 'Practical skill in living well and making thoughtful, ethical choices.',
    'shepherd': 'An image of attentive care, protection, guidance, and provision.',
    'light': 'A metaphor for clarity, truth, goodness, and life overcoming darkness.',
    'heart': 'In biblical thought, the center of mind, will, emotions, and motives.',
    'spirit': 'Breath, wind, or life-giving presence energizing faith and character.',
    'glory': 'Weight, honor, and visible radiance reflecting supreme worth.',
    'salvation': 'Rescue, healing, and restoration to wholeness.',
    'repent': 'A change of mind and direction — turning away from harm toward what is good.',
    'blessed': 'Deeply favored or flourishing regardless of temporary circumstances.',
    'humble': 'Grounded self-awareness that resists arrogance and stays open to others.',
    'endure': 'Steady perseverance through pressure without losing purpose.',
    'truth': 'Reliability, honesty, and faithfulness to reality.',
    'joy': 'Deep gladness anchored in meaning and gratitude, deeper than passing mood.',
  },
  conclusionMarkers: const ['therefore', 'wherefore'],
  reasonMarkers: const ['for', 'because'],
  contrastMarkers: const ['but', 'yet', 'however'],
  cueConclusion:
      'It opens with a conclusion marker ("therefore"), linking directly to the argument in the preceding verses.',
  cueReason:
      'It includes a reasoning marker ("for"/"because"), giving the basis for what was just stated.',
  cueContrast:
      'A contrast word ("but"/"yet") signals an important shift in perspective worth noticing.',
  cueQuestion:
      'Because it uses a question, it invites the reader to pause and examine their own assumptions.',
  cuePrevVerse: (n) =>
      'Read alongside verse $n for fuller flow and immediate context.',
  explainLead: (book, chapter, summary) =>
      'In $book $chapter, this passage $summary',
  explainSecondary: (t) => ', while also connecting to ${t.toLowerCase()}',
  explainTerms: (terms) =>
      ' Paying attention to $terms helps unpack the core emphasis of the sentence.',
  andWord: 'and',
  reflectionExtra:
      'What single word or phrase stands out most to you here, and why might it matter today?',
  prayerBuilder: (ref, primary, secondary) =>
      'Lord, thank You for the reminder in $ref. Please $primary'
      '${secondary != null ? ', and $secondary' : ''}. '
      'Help me carry this truth gently into my conversations and choices today. Amen.',
  genreContextBuilder: (index, name, standardCanon) {
    if (!standardCanon) {
      return 'Read $name within the surrounding chapter flow, noticing repeated words, tone, and speaker.';
    }
    if (index <= 4) {
      return '$name belongs to the Pentateuch (Torah) — foundational narratives, covenants, and laws shaping Israel’s early story.';
    }
    if (index <= 16) {
      return '$name is a Historical book, tracing real human choices, leadership, failure, and faithfulness over generations.';
    }
    if (index <= 21) {
      return '$name is Poetry & Wisdom literature, using imagery, parallelism, and honest emotion meant to be pondered slowly.';
    }
    if (index <= 26) {
      return '$name is a Major Prophet, calling a community back to integrity while pointing toward lasting hope and renewal.';
    }
    if (index <= 38) {
      return '$name is a Minor Prophet — brief, vivid messages connecting everyday justice with covenant faithfulness.';
    }
    if (index <= 42) {
      return '$name is a Gospel account portraying the life, teachings, compassion, death, and resurrection of Jesus.';
    }
    if (index == 43) {
      return 'Acts records the early church spreading across cultures through prayer, boldness, and practical community.';
    }
    if (index <= 56) {
      return '$name is a Pauline Epistle — a pastoral letter addressing real questions inside an early Christian community.';
    }
    if (index <= 64) {
      return '$name is a General Epistle offering grounded encouragement for enduring faithfully in everyday life.';
    }
    return '$name is Apocalyptic Prophecy using symbolic imagery to assure readers that hope and justice endure.';
  },
  fallbackThemeIndices: const [3, 0],
);

// ---------------------------------------------------------------------------
// CEBUANO (ceb)
// ---------------------------------------------------------------------------
final AiLocalePack _cebPack = AiLocalePack(
  code: 'ceb',
  labels: const SQriptureInsightLabels(
    badge: 'AI NGA PANGLANTAW',
    copiedSnackbar: 'Nakopya na ang panlantaw',
    copyTooltip: 'Kopyaha ang panlantaw',
    explanationHeader: 'KAHULUGAN UG KONTEKSTO',
    wordStudyHeader: 'PAGTUN-AN SA MGA PULONG',
    reflectionHeader: 'MGA PANGUTANA SA PAGPAMALANDONG',
    prayerHeader: 'PAGSUGOD SA PAG-AMPO',
    relatedHeader: 'MGA MAY KALABUTANG BERSIKULO',
    shareSubtitle: 'Offline nga Panlantaw',
    shareThemes: 'Mga Tema',
    shareContext: 'Konteksto',
    shareExplanation: 'Kahulugan',
    shareKeyTerms: 'Importante nga mga Pulong',
    shareReflection: 'Mga Pangutana sa Pagpamalandong',
    sharePrayer: 'Pag-ampo',
  ),
  themes: const [
    AiThemeSpec(
      name: 'Pagtuo ug Pagsalig',
      keywords: [
        'pagtuo', 'tuo', 'mutuo', 'motuo', 'pagsalig', 'salig', 'misalig',
        'paglaom', 'paglaum', 'laom', 'matinumanon', 'saad', 'gisaad',
        'kasigurohan', 'nagsalig',
      ],
      summary:
          'nagpasiugda sa pagsalig sa Dios bisan kon dili pa makita dayon ang sangputanan',
      question:
          'Diin sa imong kinabuhi karon ka gidapit sa pagsalig imbes nga kontrolahon ang tanan?',
      prayerLine:
          'lig-ona ang akong pagsalig kon daw walay klaro ang dalan sa unahan',
    ),
    AiThemeSpec(
      name: 'Gugma ug Kaluoy',
      keywords: [
        'gugma', 'gihigugma', 'higugma', 'kaluoy', 'maloloy-on', 'maluluy-on',
        'kalumo', 'kaayo', 'igsoon', 'isigkatawo', 'silingan', 'kasingkasing',
        'hinigugma', 'minahal', 'pagmahal',
      ],
      summary:
          'nagpakita sa aktibo ug masakripisyo nga gugma ug kaluoy ngadto sa uban',
      question:
          'Kinsa ang usa ka tawo nga mahimo nimong pakitaan og praktikal nga kaayo o pailob karong semanaha?',
      prayerLine:
          'tudloi ako sa paghigugma sa uban uban ang pailob, kamatinud-anon, ug pag-atiman',
    ),
    AiThemeSpec(
      name: 'Kalinaw ug Kahupayan',
      keywords: [
        'kalinaw', 'linaw', 'pahulay', 'kahupayan', 'hupay', 'dalangpanan',
        'panalipod', 'kabalaka', 'nabalaka', 'kasakit', 'kaguol', 'kapoy',
        'palas-anon', 'magbalantay', 'hilak', 'luha',
      ],
      summary:
          'naghatag og kalig-on ug dalangpanan sa panahon sa kapit-os, kaguol, o kalibog',
      question:
          'Unsa nga palas-anon o kabalaka ang imong gidala karon nga mahimo nimong ibutang aron makapahulay?',
      prayerLine:
          'ilisi ang akong kabalaka sa Imong makanunayong kalinaw',
    ),
    AiThemeSpec(
      name: 'Kaalam ug Giya',
      keywords: [
        'kaalam', 'maalamon', 'pagsabot', 'kahibalo', 'tambag', 'dalan',
        'agianan', 'kahayag', 'lampara', 'giya', 'tultolan', 'kamatuoran',
        'tudlo', 'pagtulon-an', 'katuigan', 'alam',
      ],
      summary:
          'nagtudlo sa maampingong pag-ila ug paglakaw sa katin-awan imbes sa pagdali-dali',
      question:
          'Unsa nga desisyon sa imong atubangan ang mas maayong hinayhinayan ug pangayoan og kaalam sa dili pa buhaton?',
      prayerLine:
          'hatagi ako og klarong pagsabot sa pagpili kon unsay maalamon ug tinuod',
    ),
    AiThemeSpec(
      name: 'Kusog ug Kaisog',
      keywords: [
        'kusog', 'lig-on', 'malig-on', 'kaisog', 'isog', 'kahadlok', 'hadlok',
        'nahadlok', 'paglahutay', 'lahutay', 'barog', 'bato', 'kuta',
        'taming', 'gahom', 'gahum', 'kadaogan', 'daog',
      ],
      summary:
          'nagdasig og kalig-on ug kaisog taliwala sa pagsulay, oposisyon, o kakapoy',
      question:
          'Unsa nga hagit ang nakapatintal kanimo nga moatras, ug unsa ang usa ka maisogon nga lakang nga imong mahimo?',
      prayerLine:
          'bag-oha ang akong kusog ug tabangi ako nga mobarog nga malig-on uban ang kaisog',
    ),
    AiThemeSpec(
      name: 'Pasaylo ug Grasya',
      keywords: [
        'pasaylo', 'gipasaylo', 'grasya', 'kaluoy', 'sala', 'kalapasan',
        'hinloan', 'hugas', 'uli', 'paghinulsol', 'hinulsol', 'kumpisal',
        'pagtubos', 'gitubos', 'panalangin',
      ],
      summary:
          'nagpasiugda sa walay bayad nga grasya, tinuod nga paghinulsol, ug kagawasan sa pagbuhi sa kayugot',
      question:
          'Aduna bay kasuko batok sa imong kaugalingon o sa uban nga andam ka nang sugdan og buhi?',
      prayerLine:
          'tabangi ako nga modawat sa grasya ug mohatag og pasaylo nga kinasingkasing',
    ),
    AiThemeSpec(
      name: 'Pag-ampo ug Pagdayeg',
      keywords: [
        'ampo', 'pag-ampo', 'pagdayeg', 'dayeg', 'awit', 'simba', 'pagsimba',
        'pasalamat', 'salamat', 'himaya', 'bulahan', 'panalangin', 'tawag',
        'pangayo', 'pangita', 'tuktok', 'kalipay', 'malipay', 'maya',
      ],
      summary:
          'nagpakita kon unsaon paghimo ang ordinaryong mga higayon ngadto sa pag-ampo, pasalamat, ug pagdayeg',
      question:
          'Unsa ang usa ka konkreto nga butang nga mahimo nimong ipasalamat sa Dios karon sa dili pa mangayo og bag-o?',
      prayerLine:
          'hupti ang akong kasingkasing nga mapasalamaton ug kanunayng andam sa pag-ampo',
    ),
    AiThemeSpec(
      name: 'Hustisya ug Integridad',
      keywords: [
        'hustisya', 'matarong', 'pagkamatarong', 'tarong', 'matinud-anon',
        'kamatuoran', 'kabus', 'gidaugdaug', 'balo', 'ilo', 'hukom',
        'balaod', 'sugo', 'tuman', 'pagtuman',
      ],
      summary:
          'nagdugtong sa integridad sa kasingkasing ngadto sa kaangayan, kamatinud-anon, ug pag-atiman sa mga huyang',
      question:
          'Diin kinahanglang magkatugma pa ang imong mga pulong ug buhat sa kon unsay imong nahibaloan nga husto?',
      prayerLine:
          'umola ang akong kinaiya padulong sa kamatinud-anon, pagkamapaubsanon, ug kaangayan',
    ),
    AiThemeSpec(
      name: 'Pagkamapaubsanon ug Pag-alagad',
      keywords: [
        'mapaubsanon', 'paubos', 'alagad', 'pag-alagad', 'sulugoon', 'aghop',
        'garbo', 'mapahitas-on', 'kinagamyan', 'hatag', 'manggihatagon',
        'tabang', 'buhat', 'pas-an',
      ],
      summary:
          'nagpahinumdom nga ang tinuod nga kadako makaplagan sa mapaubsanon ug hilom nga pag-alagad',
      question:
          'Unsa nga gamayng buhat sa pag-alagad ang mahimo nimong buhaton karon nga walay gihulat nga pagdayeg?',
      prayerLine:
          'hupti ako nga mapaubsanon ug andam sa pag-alagad diin adunay panginahanglan',
    ),
    AiThemeSpec(
      name: 'Kaluwasan ug Bag-ong Kinabuhi',
      keywords: [
        'kaluwasan', 'luwas', 'giluwas', 'manluluwas', 'walay kataposan',
        'kinabuhi', 'krus', 'dugo', 'pagkabanhaw', 'gibanhaw', 'bag-o',
        'espiritu', 'langit', 'gingharian', 'kasabotan', 'cristo', 'jesus',
      ],
      summary:
          'nagsentro sa pagbag-o, pagluwas, ug sa saad sa bag-ong kinabuhi',
      question:
          'Giunsa pagbag-o sa saad sa pagbag-o ang imong pagtan-aw sa imong kasamtangang kahimtang?',
      prayerLine:
          'pahinumdomi ako matag adlaw sa paglaom ug bag-ong kinabuhi nga gisaad niining bersikuloha',
    ),
    AiThemeSpec(
      name: 'Paglalang ug Probisyon',
      keywords: [
        'yuta', 'langit', 'adlaw', 'bulan', 'bitoon', 'bituon', 'dagat',
        'tubig', 'tinapay', 'pagkaon', 'ani', 'binhi', 'bunga', 'tanom',
        'uma', 'gibuhat', 'gilalang', 'magbubuhat', 'panginahanglan',
      ],
      summary:
          'nagdani sa pagtagad ngadto sa paglalang sa Dios, kahusay, ug inadlaw-adlaw nga probisyon',
      question:
          'Diin nimo makita ang usa ka gamayng timailhan sa probisyon o katahom sa imong adlaw-adlaw nga rutina karon?',
      prayerLine:
          'ablihi ang akong mga mata aron mailhan ang Imong probisyon sa gagmay ug ordinaryong mga butang',
    ),
  ],
  lexicon: const {
    'grasya': 'Pabor o kaayo nga gihatag nga libre ug wala gihaguan.',
    'kaluoy': 'Malooyon nga pagpugong ug aktibong tabang ngadto sa nanginahanglan o nakasala.',
    'kalinaw': 'Shalom — kahingpitan, panaghiusa, ug kalig-on sa hunahuna, dili lang ang pagkawala sa gubat.',
    'pagkamatarong': 'Pagkinabuhi sa husto nga relasyon sa Dios ug patas nga pagtratar sa uban.',
    'kasabotan': 'Usa ka sagrado ug lig-on nga saad o relasyon nga gibase sa pagkamatinumanon.',
    'pagtuo': 'Aktibong pagsalig ug pagkamaunungon nga makita sa pamaagi sa pagkinabuhi.',
    'paglaom': 'Masaligon nga pagpaabot nga nakagamot sa saad, dili lang pangandoy.',
    'paglaum': 'Masaligon nga pagpaabot nga nakagamot sa saad, dili lang pangandoy.',
    'kaalam': 'Praktikal nga kahanas sa maayong pagkinabuhi ug maampingong pagpili.',
    'magbalantay': 'Larawan sa mainampingong pag-atiman, panalipod, paggiya, ug pagtagana.',
    'kahayag': 'Simbolo sa katin-awan, kamatuoran, kaayo, ug kinabuhi nga nagbuntog sa kangitngit.',
    'kasingkasing': 'Sa hunahuna sa Bibliya, ang sentro sa hunahuna, kabubut-on, pagbati, ug motibo.',
    'espiritu': 'Ginhawa, hangin, o presensya nga naghatag og kinabuhi ug kusog sa pagtuo.',
    'himaya': 'Dungog, kadako, ug makita nga kahayag nga nagpakita sa labing taas nga bili.',
    'kaluwasan': 'Pagluwas, pag-ayo, ug pagbalik sa kahingpitan.',
    'paghinulsol': 'Pagbag-o sa hunahuna ug direksyon — pagtalikod sa daotan padulong sa maayo.',
    'bulahan': 'Labi nga gipanalanginan o mauswagon bisan pa sa temporaryong kalisdanan.',
    'mapaubsanon': 'Husto nga pagtan-aw sa kaugalingon nga layo sa garbo ug abli sa uban.',
    'paglahutay': 'Makanunayong pag-antos o pagpadayon taliwala sa pagsulay nga walay pagkawala sa tumong.',
    'kamatuoran': 'Kasasaligan, kamatinud-anon, ug pagkamaunungon sa tinuod.',
    'kalipay': 'Lawom nga pagmaya nga nakagamot sa kahulugan ug pasalamat.',
  },
  conclusionMarkers: const ['busa', 'tungod niini'],
  reasonMarkers: const ['kay', 'tungod'],
  contrastMarkers: const ['apan', 'pero', 'bisan'],
  cueConclusion:
      'Nagsugod kini sa pulong nga nagpakita og sangputanan ("busa"), nga nagdugtong sa argumento sa miaging mga bersikulo.',
  cueReason:
      'Naglakip kini og pulong nga naghatag og rason ("kay"/"tungod"), nga nagpasabot sa basehan sa gisulti.',
  cueContrast:
      'Ang pulong nga nagpakita og kalainan ("apan"/"bisan") nagtimaan og importanteng pagbalhin sa panglantaw.',
  cueQuestion:
      'Tungod kay naggamit kini og pangutana, gidapit niini ang magbabasa sa paghunong ug pagsusi sa iyang kaugalingon.',
  cuePrevVerse: (n) =>
      'Basaha uban sa bersikulo $n alang sa mas klarong dagan ug konteksto.',
  explainLead: (book, chapter, summary) =>
      'Sa $book $chapter, kini nga bersikulo $summary',
  explainSecondary: (t) => ', ug nagdugtong usab kini sa tema nga ${t.toLowerCase()}',
  explainTerms: (terms) =>
      ' Ang paghatag og pagtagad sa $terms makatabang sa pagsabot sa pinaka-sentro nga mensahe niini.',
  andWord: 'ug',
  reflectionExtra:
      'Unsa nga usa ka pulong o hugpong sa mga pulong ang pinakanitatak kanimo dinhi, ug ngano nga importante kini karon?',
  prayerBuilder: (ref, primary, secondary) =>
      'Ginoo, salamat sa pahinumdom sa $ref. Palihog $primary'
      '${secondary != null ? ', ug $secondary' : ''}. '
      'Tabangi ako sa pagdala niining kamatuoran sa akong mga pulong ug desisyon karong adlawa. Amen.',
  genreContextBuilder: (index, name, standardCanon) {
    if (!standardCanon) {
      return 'Basaha ang $name sulod sa dagan sa kapitulo, ug bantayi ang mga gibalik-balik nga pulong, tono, ug nagsulti.';
    }
    if (index <= 4) {
      return 'Ang $name kabahin sa Pentateuch (Torah) — mga sukaranang sugilanon, kasabotan, ug balaod sa sinugdanan sa Israel.';
    }
    if (index <= 16) {
      return 'Ang $name usa ka Makasaysayanong basahon nga nagsubay sa tinuod nga mga desisyon, pagpangulo, kapakyasan, ug pagkamatinumanon.';
    }
    if (index <= 21) {
      return 'Ang $name kabahin sa Balak ug Kaalam nga naggamit og hulagway, pagkasama, ug tinuod nga emosyon nga angay hinayhinayan pagpamalandong.';
    }
    if (index <= 26) {
      return 'Ang $name usa ka Dakong Propeta nga nagtawag sa katawhan balik sa integridad samtang nagpunting sa malungtarong paglaom.';
    }
    if (index <= 38) {
      return 'Ang $name usa ka Gamayng Propeta — mugbo ug tin-aw nga mensahe nga nagdugtong sa hustisya ug pagkamatinumanon.';
    }
    if (index <= 42) {
      return 'Ang $name usa ka Ebanghelyo nga nagpakita sa kinabuhi, pagtulon-an, kaluoy, kamatayon, ug pagkabanhaw ni Jesus.';
    }
    if (index == 43) {
      return 'Ang Buhat nagtala sa unang simbahan nga mikaylap pinaagi sa pag-ampo, kaisog, ug tinuod nga panag-igsoonay.';
    }
    if (index <= 56) {
      return 'Ang $name usa ka Sulat ni Pablo — pastoral nga sulat nga mitubag sa tinuod nga mga pangutana sa unang mga Kristohanon.';
    }
    if (index <= 64) {
      return 'Ang $name usa ka Kinatibuk-ang Sulat nga naghatag og lig-on nga pagdasig aron makalahutay sa adlaw-adlaw nga pagkinabuhi.';
    }
    return 'Ang $name usa ka Propesiya nga naggamit og mga simbolo aron pasaligon ang magbabasa nga ang paglaom ug hustisya mopatigbabaw.';
  },
  fallbackThemeIndices: const [3, 0],
);

// ---------------------------------------------------------------------------
// TAGALOG (tl)
// ---------------------------------------------------------------------------
final AiLocalePack _tlPack = AiLocalePack(
  code: 'tl',
  labels: const SQriptureInsightLabels(
    badge: 'AI NA PANANAW',
    copiedSnackbar: 'Nakopya na ang pananaw',
    copyTooltip: 'Kopyahin ang pananaw',
    explanationHeader: 'PALIWANAG AT KONTEKSTO',
    wordStudyHeader: 'PAG-AARAL NG MGA SALITA',
    reflectionHeader: 'MGA TANONG SA PAGNINILAY',
    prayerHeader: 'SIMULA NG PANALANGIN',
    relatedHeader: 'MGA KAUGNAY NA TALATA',
    shareSubtitle: 'Offline na Pananaw',
    shareThemes: 'Mga Tema',
    shareContext: 'Konteksto',
    shareExplanation: 'Paliwanag',
    shareKeyTerms: 'Mahahalagang Salita',
    shareReflection: 'Mga Tanong sa Pagninilay',
    sharePrayer: 'Panalangin',
  ),
  themes: const [
    AiThemeSpec(
      name: 'Pananampalataya at Tiwala',
      keywords: [
        'pananampalataya', 'sumampalataya', 'tiwala', 'magtiwala', 'pag-asa',
        'tapat', 'pangako', 'ipinangako', 'maniwala', 'naniwala',
      ],
      summary: 'nagbibigay-diin sa pagtitiwala sa Diyos kahit hindi pa agad nakikita ang resulta',
      question:
          'Saang bahagi ng iyong buhay ka tinatawag na magtiwala sa halip na kontrolin ang lahat?',
      prayerLine: 'palakasin Mo ang aking tiwala kapag hindi malinaw ang daan sa unahan',
    ),
    AiThemeSpec(
      name: 'Pag-ibig at Habag',
      keywords: [
        'pag-ibig', 'ibig', 'iniibig', 'mahal', 'awa', 'habag', 'maawain',
        'kabaitan', 'kapatid', 'kapwa', 'puso', 'minamahal',
      ],
      summary: 'nagtatampok ng aktibo at tapat na pag-ibig at habag sa kapwa',
      question:
          'Sino ang isang taong maaari mong pagpakitaan ng praktikal na kabaitan ngayong linggo?',
      prayerLine: 'turuan Mo akong magmahal nang may pasensya, katapatan, at malasakit',
    ),
    AiThemeSpec(
      name: 'Kapayapaan at Aliw',
      keywords: [
        'kapayapaan', 'payapa', 'pahinga', 'aliw', 'kanlungan', 'balisa',
        'kabalisaan', 'pagod', 'pasanin', 'pastol', 'luha', 'iyak',
      ],
      summary: 'nagbibigay ng kapanatagan at kanlungan sa panahon ng pagod, lungkot, o pag-aalala',
      question:
          'Anong pasanin o alalahanin ang dala mo ngayon na maaari mong ipagkatiwala upang makapagpahinga?',
      prayerLine: 'palitan Mo ang aking pagkabalisa ng Iyong matatag na kapayapaan',
    ),
    AiThemeSpec(
      name: 'Karunungan at Gabay',
      keywords: [
        'karunungan', 'marunong', 'unawa', 'kaalaman', 'payo', 'daan',
        'landas', 'ilaw', 'liwanag', 'gabay', 'katotohanan', 'turo', 'aral',
      ],
      summary: 'nagtuturo ng maingat na pagpapasya at paglakad sa liwanag sa halip na pagmamadali',
      question:
          'Anong desisyon sa harap mo ang makikinabang kung hihinto ka muna upang humingi ng karunungan?',
      prayerLine: 'bigyan Mo ako ng malinaw na pag-unawa upang piliin ang tama at marunong',
    ),
    AiThemeSpec(
      name: 'Lakas at Katapangan',
      keywords: [
        'lakas', 'malakas', 'tapang', 'katapangan', 'takot', 'natatakot',
        'tibay', 'magtiis', 'bato', 'kuta', 'kapangyarihan', 'tagumpay',
      ],
      summary: 'naghihikayat ng katatagan at tapang sa harap ng pagsubok o pagod',
      question:
          'Anong hamon ang nagpapaisip sa iyong umatras, at ano ang isang matapang na hakbang na magagawa mo?',
      prayerLine: 'panibaguhin Mo ang aking lakas at tulungan akong manindigan nang may tapang',
    ),
    AiThemeSpec(
      name: 'Pagpapatawad at Biyaya',
      keywords: [
        'patawad', 'pagpapatawad', 'biyaya', 'awa', 'kasalanan', 'linisin',
        'pagsisisi', 'magsisi', 'tubos', 'tinubos', 'pagpapanumbalik',
      ],
      summary: 'nagpapakita ng walang bayad na biyaya, tapat na pagsisisi, at paglaya mula sa sama ng loob',
      question:
          'May hinanakit ka ba sa iyong sarili o sa iba na handa mo nang simulang palayain?',
      prayerLine: 'tulungan Mo akong tanggapin ang biyaya at magpatawad nang malaya',
    ),
    AiThemeSpec(
      name: 'Panalangin at Papuri',
      keywords: [
        'panalangin', 'manalangin', 'papuri', 'puri', 'awit', 'samba',
        'pasalamat', 'salamat', 'kaluwalhatian', 'pinagpala', 'humingi',
        'hanap', 'galak', 'kagalakan',
      ],
      summary: 'nagpapakita kung paano gawing panalangin, pasasalamat, at papuri ang bawat sandali',
      question:
          'Ano ang isang kongkretong bagay na maipagpapasalamat mo sa Diyos ngayon bago humingi ng bago?',
      prayerLine: 'panatilihin Mo ang puso kong mapagpasalamat at laging handang manalangin',
    ),
    AiThemeSpec(
      name: 'Katarungan at Katapatan',
      keywords: [
        'katarungan', 'matuwid', 'katuwiran', 'tapat', 'katotohanan',
        'dukha', 'inaapi', 'babaing balo', 'ulila', 'hatol', 'kautusan',
        'utos', 'sundin',
      ],
      summary: 'nag-uugnay sa panloob na katapatan, katarungan, at pagkalinga sa mga nangangailangan',
      question:
          'Saan kailangang mas tumugma ang iyong mga salita at gawa sa alam mong tama?',
      prayerLine: 'hubugin Mo ang aking pagkatao tungo sa katapatan, kapakumbabaan, at katarungan',
    ),
    AiThemeSpec(
      name: 'Kapakumbabaan at Paglilingkod',
      keywords: [
        'mapagpakumbaba', 'kapakumbabaan', 'lingkod', 'paglilingkod', 'maamo',
        'palalo', 'pagmamataas', 'magbigay', 'tulong', 'gawa',
      ],
      summary: 'nagpapaalala na ang tunay na kadakilaan ay matatagpuan sa tahimik at mapagpakumbabang paglilingkod',
      question:
          'Anong maliit na paglilingkod ang magagawa mo ngayon nang hindi naghihintay ng papuri?',
      prayerLine: 'panatilihin Mo akong mapagpakumbaba at handang maglingkod kung saan may pangangailangan',
    ),
    AiThemeSpec(
      name: 'Kaligtasan at Bagong Buhay',
      keywords: [
        'kaligtasan', 'ligtas', 'iniligtas', 'tagapagligtas', 'walang hanggan',
        'buhay', 'krus', 'dugo', 'muling pagkabuhay', 'bago', 'espiritu',
        'langit', 'kaharian', 'tipan', 'cristo', 'jesus',
      ],
      summary: 'nakasentro sa pagbabago, pagliligtas, at pangako ng bagong buhay',
      question:
          'Paano binabago ng pangako ng bagong buhay ang pananaw mo sa kasalukuyang yugto mo?',
      prayerLine: 'ipaalala Mo sa akin araw-araw ang pag-asa at bagong buhay na ipinangako rito',
    ),
    AiThemeSpec(
      name: 'Paglalang at Paglalaan',
      keywords: [
        'lupa', 'langit', 'araw', 'buwan', 'bituin', 'dagat', 'tubig',
        'tinapay', 'pagkain', 'ani', 'binhi', 'bunga', 'nilikha', 'lumikha',
      ],
      summary: 'nagpapakita ng pagiging malikhain ng Diyos, kaayusan, at pang-araw-araw na paglalaan',
      question:
          'Saan mo makikita ang isang maliit na tanda ng paglalaan o ganda sa iyong karaniwang araw ngayon?',
      prayerLine: 'buksan Mo ang aking mga mata upang makita ang Iyong paglalaan sa maliliit na bagay',
    ),
  ],
  lexicon: const {
    'biyaya': 'Kagandahang-loob o pabor na ibinibigay nang libre at hindi pinaghirapan.',
    'awa': 'Mahabaging pagpipigil at aktibong pagtulong sa nangangailangan o nagkamali.',
    'kapayapaan': 'Shalom — kabuuan, pagkakaisa, at katatagan, hindi lamang kawalan ng gulo.',
    'katuwiran': 'Pamumuhay nang tama sa harap ng Diyos at makatarungan sa kapwa.',
    'tipan': 'Isang sagradong kasunduan na nakabatay sa katapatan at pangako.',
    'pananampalataya': 'Aktibong pagtitiwala at katapatan na nakikita sa paraan ng pamumuhay.',
    'pag-asa': 'May kumpiyansang paghihintay na nakaugat sa pangako.',
    'karunungan': 'Praktikal na kakayahang mamuhay nang maayos at gumawa ng matalinong pasya.',
    'pastol': 'Larawan ng maingat na pag-aalaga, proteksyon, at gabay.',
    'liwanag': 'Sagisag ng linaw, katotohanan, kabutihan, at buhay na dumaraig sa dilim.',
    'puso': 'Sa kaisipang biblikal, ang sentro ng isip, kalooban, damdamin, at motibo.',
    'espiritu': 'Hininga o presensyang nagbibigay-buhay at lakas sa pananampalataya.',
    'kaluwalhatian': 'Karangalan, bigat, at nakikitang ningning ng kataas-taasang halaga.',
    'kaligtasan': 'Pagliligtas, pagpapagaling, at pagbabalik sa kabuuan.',
    'pagsisisi': 'Pagbabago ng isip at direksyon — pagtalikod sa mali patungo sa mabuti.',
    'pinagpala': 'Lubos na pinapaboran o umuunlad sa kabila ng pansamantalang kalagayan.',
    'mapagpakumbaba': 'Totoong pagkilala sa sarili na malayo sa kayabangan.',
    'katotohanan': 'Katapatan, pagiging maaasahan, at pagiging totoo.',
    'kagalakan': 'Malalim na saya na nakaugat sa kahulugan at pasasalamat.',
  },
  conclusionMarkers: const ['kaya', 'samakatuwid'],
  reasonMarkers: const ['sapagkat', 'dahil'],
  contrastMarkers: const ['ngunit', 'subalit', 'datapwat', 'pero'],
  cueConclusion:
      'Nagsisimula ito sa salitang nagpapakita ng konklusyon ("kaya"/"samakatuwid"), na nag-uugnay sa naunang argumento.',
  cueReason:
      'Naglalaman ito ng salitang nagbibigay ng dahilan ("sapagkat"/"dahil"), na nagpapaliwanag ng batayan ng pahayag.',
  cueContrast:
      'Isang salitang nagpapakita ng pagkakaiba ("ngunit"/"subalit") ang nagpapahiwatig ng mahalagang pagbabago sa pananaw.',
  cueQuestion:
      'Dahil gumagamit ito ng tanong, inaanyayahan nito ang mambabasa na huminto at suriin ang sarili.',
  cuePrevVerse: (n) =>
      'Basahin kasama ng talata $n para sa mas buong daloy at konteksto.',
  explainLead: (book, chapter, summary) =>
      'Sa $book $chapter, ang talatang ito ay $summary',
  explainSecondary: (t) => ', habang nauugnay din sa ${t.toLowerCase()}',
  explainTerms: (terms) =>
      ' Ang pagbibigay-pansin sa $terms ay tumutulong upang maunawaan ang pangunahing diin nito.',
  andWord: 'at',
  reflectionExtra:
      'Anong isang salita o parirala ang pinakatumatak sa iyo rito, at bakit ito mahalaga ngayon?',
  prayerBuilder: (ref, primary, secondary) =>
      'Panginoon, salamat sa paalala sa $ref. Pakiusap, $primary'
      '${secondary != null ? ', at $secondary' : ''}. '
      'Tulungan Mo akong dalhin ang katotohanang ito sa aking mga salita at desisyon ngayong araw. Amen.',
  genreContextBuilder: (index, name, standardCanon) {
    if (!standardCanon) {
      return 'Basahin ang $name ayon sa daloy ng kabanata, at pansinin ang mga inuulit na salita at tono.';
    }
    if (index <= 4) {
      return 'Ang $name ay kabilang sa Pentateuch (Torah) — mga pangunahing salaysay, tipan, at kautusan ng Israel.';
    }
    if (index <= 16) {
      return 'Ang $name ay isang Makasaysayang aklat na nagpapakita ng mga tunay na pasya, pamumuno, at katapatan.';
    }
    if (index <= 21) {
      return 'Ang $name ay panitikang Tula at Karunungan na gumagamit ng imahe at tapat na damdaming marapat pagnilayan.';
    }
    if (index <= 26) {
      return 'Ang $name ay isang Pangunahing Propeta na nananawagan sa katapatan habang nagpapakita ng pag-asa.';
    }
    if (index <= 38) {
      return 'Ang $name ay isang Maliit na Propeta — maikli at malinaw na mensahe tungkol sa katarungan at katapatan.';
    }
    if (index <= 42) {
      return 'Ang $name ay isang Ebanghelyo na naglalarawan ng buhay, turo, habag, kamatayan, at muling pagkabuhay ni Jesus.';
    }
    if (index == 43) {
      return 'Ang Mga Gawa ay nagtatala ng paglaganap ng unang iglesya sa pamamagitan ng panalangin at katapangan.';
    }
    if (index <= 56) {
      return 'Ang $name ay isang Sulat ni Pablo na tumutugon sa mga tunay na tanong ng mga unang Kristiyano.';
    }
    if (index <= 64) {
      return 'Ang $name ay isang Pangkalahatang Sulat na nagbibigay ng pampatibay-loob sa pang-araw-araw na pagtitiis.';
    }
    return 'Ang $name ay Propesiya na gumagamit ng simbolismo upang tiyakin na mananaig ang pag-asa at katarungan.';
  },
  fallbackThemeIndices: const [3, 0],
);

// ---------------------------------------------------------------------------
// SPANISH (es)
// ---------------------------------------------------------------------------
final AiLocalePack _esPack = AiLocalePack(
  code: 'es',
  labels: const SQriptureInsightLabels(
    badge: 'PERSPECTIVA IA',
    copiedSnackbar: 'Perspectiva copiada al portapapeles',
    copyTooltip: 'Copiar perspectiva',
    explanationHeader: 'EXPLICACIÓN Y CONTEXTO',
    wordStudyHeader: 'ESTUDIO DE PALABRAS CLAVE',
    reflectionHeader: 'PREGUNTAS DE REFLEXIÓN',
    prayerHeader: 'INICIO DE ORACIÓN',
    relatedHeader: 'PASAJES RELACIONADOS',
    shareSubtitle: 'Perspectiva sin conexión',
    shareThemes: 'Temas',
    shareContext: 'Contexto',
    shareExplanation: 'Explicación',
    shareKeyTerms: 'Términos clave',
    shareReflection: 'Preguntas de reflexión',
    sharePrayer: 'Oración',
  ),
  themes: const [
    AiThemeSpec(
      name: 'Fe y Confianza',
      keywords: [
        'fe', 'creer', 'cree', 'confianza', 'confiar', 'confía', 'esperanza',
        'fiel', 'promesa', 'prometió',
      ],
      summary: 'llama a confiar en Dios más allá de lo que se ve de inmediato',
      question:
          '¿En qué área de tu vida se te invita hoy a confiar en lugar de controlar el resultado?',
      prayerLine: 'fortalece mi confianza cuando el camino parezca incierto',
    ),
    AiThemeSpec(
      name: 'Amor y Compasión',
      keywords: [
        'amor', 'ama', 'amado', 'bondad', 'compasión', 'misericordia',
        'hermano', 'prójimo', 'corazón', 'cariño',
      ],
      summary: 'resalta el amor activo y compasivo hacia los demás',
      question:
          '¿A qué persona puedes mostrar bondad o paciencia práctica esta semana?',
      prayerLine: 'enséñame a amar con paciencia, honestidad y cuidado',
    ),
    AiThemeSpec(
      name: 'Paz y Consuelo',
      keywords: [
        'paz', 'descanso', 'consuelo', 'quieto', 'refugio', 'ansiedad',
        'afán', 'cansado', 'carga', 'pastor', 'lágrimas',
      ],
      summary: 'ofrece serenidad y refugio en tiempos de estrés, duelo o incertidumbre',
      question:
          '¿Qué carga o preocupación puedes entregar hoy para descansar un momento?',
      prayerLine: 'reemplaza mi inquietud por Tu paz constante',
    ),
    AiThemeSpec(
      name: 'Sabiduría y Guía',
      keywords: [
        'sabiduría', 'sabio', 'entendimiento', 'conocimiento', 'consejo',
        'camino', 'luz', 'lámpara', 'guía', 'verdad', 'enseña',
      ],
      summary: 'apunta al discernimiento reflexivo y a caminar con claridad en lugar de prisa',
      question:
          '¿Qué decisión próxima se beneficiaría de detenerte y buscar sabiduría antes de actuar?',
      prayerLine: 'dame discernimiento claro para elegir lo sabio y verdadero',
    ),
    AiThemeSpec(
      name: 'Fuerza y Valentía',
      keywords: [
        'fuerza', 'fuerte', 'valentía', 'ánimo', 'temor', 'miedo',
        'perseverar', 'firme', 'roca', 'escudo', 'poder', 'victoria',
      ],
      summary: 'anima a la firmeza y valentía frente a la oposición o el cansancio',
      question:
          '¿Qué desafío te tienta a retroceder y cuál sería un paso valiente que puedes dar?',
      prayerLine: 'renueva mis fuerzas y ayúdame a mantenerme firme con valor',
    ),
    AiThemeSpec(
      name: 'Perdón y Gracia',
      keywords: [
        'perdón', 'perdonar', 'gracia', 'misericordia', 'pecado', 'limpiar',
        'restaurar', 'arrepentir', 'confesar', 'redención',
      ],
      summary: 'enfatiza la gracia inmerecida, la confesión sincera y la libertad del perdón',
      question:
          '¿Hay algún rencor contigo mismo o con otra persona que estés listo para soltar?',
      prayerLine: 'ayúdame a recibir la gracia con honestidad y perdonar con libertad',
    ),
    AiThemeSpec(
      name: 'Oración y Alabanza',
      keywords: [
        'orar', 'oración', 'alabanza', 'alabar', 'cantar', 'adorar',
        'gracias', 'gloria', 'bendecir', 'bendito', 'clamar', 'gozo',
      ],
      summary: 'muestra cómo convertir lo cotidiano en oración, gratitud y adoración',
      question:
          '¿Por qué cosa concreta puedes agradecer a Dios hoy antes de pedir algo nuevo?',
      prayerLine: 'mantén mi corazón atento, agradecido y pronto para orar',
    ),
    AiThemeSpec(
      name: 'Justicia e Integridad',
      keywords: [
        'justicia', 'justo', 'recto', 'honesto', 'verdad', 'pobre',
        'oprimido', 'viuda', 'huérfano', 'ley', 'mandamiento', 'obedecer',
      ],
      summary: 'conecta la integridad interior con la justicia y el cuidado de los vulnerables',
      question:
          '¿Dónde necesitan tus palabras y acciones alinearse más con lo que sabes que es correcto?',
      prayerLine: 'moldea mi carácter hacia la honestidad, humildad y justicia',
    ),
    AiThemeSpec(
      name: 'Humildad y Servicio',
      keywords: [
        'humilde', 'humildad', 'servir', 'siervo', 'manso', 'orgullo',
        'dar', 'generoso', 'ayudar', 'obra',
      ],
      summary: 'recuerda que la verdadera grandeza se halla en el servicio humilde',
      question:
          '¿Qué pequeño acto de servicio puedes hacer hoy en silencio sin buscar crédito?',
      prayerLine: 'mantenme humilde y dispuesto a servir donde haya necesidad',
    ),
    AiThemeSpec(
      name: 'Salvación y Nueva Vida',
      keywords: [
        'salvación', 'salvar', 'salvador', 'eterno', 'vida', 'cruz',
        'sangre', 'resurrección', 'nuevo', 'espíritu', 'cielo', 'reino',
        'pacto', 'cristo', 'jesús',
      ],
      summary: 'se centra en la renovación, liberación y promesa de nueva vida',
      question:
          '¿Cómo cambia recordar la promesa de renovación tu mirada sobre esta etapa?',
      prayerLine: 'recuérdame cada día la esperanza y nueva vida prometidas aquí',
    ),
    AiThemeSpec(
      name: 'Creación y Provisión',
      keywords: [
        'tierra', 'cielo', 'sol', 'luna', 'estrellas', 'mar', 'agua',
        'pan', 'comida', 'cosecha', 'semilla', 'fruto', 'creó', 'creador',
      ],
      summary: 'dirige la mirada hacia la creatividad de Dios y su provisión diaria',
      question:
          '¿Dónde notas hoy una pequeña señal de provisión o belleza en tu rutina?',
      prayerLine: 'abre mis ojos para reconocer Tu provisión en lo sencillo y cotidiano',
    ),
  ],
  lexicon: const {
    'gracia': 'Favor inmerecido dado libremente, no por méritos propios.',
    'misericordia': 'Compasión activa y ayuda ofrecida a quien está en necesidad o falta.',
    'paz': 'Shalom — plenitud, armonía y bienestar firme, más allá de la ausencia de conflicto.',
    'justicia': 'Vivir en relación correcta con Dios y actuar con rectitud hacia los demás.',
    'pacto': 'Una relación solemne basada en fidelidad y promesas compartidas.',
    'fe': 'Confianza activa y leal expresada en la forma de vivir.',
    'esperanza': 'Expectativa firme basada en la promesa, no un simple deseo.',
    'sabiduría': 'Habilidad práctica para vivir bien y tomar decisiones prudentes.',
    'pastor': 'Imagen de cuidado atento, protección, guía y provisión.',
    'luz': 'Metáfora de claridad, verdad, bondad y vida sobre la oscuridad.',
    'corazón': 'Centro de la mente, voluntad, emociones y motivos.',
    'espíritu': 'Aliento o presencia dadora de vida que fortalece la fe.',
    'gloria': 'Honor, peso y resplandor visible de valor supremo.',
    'salvación': 'Rescate, sanidad y restauración a la plenitud.',
    'arrepentir': 'Cambio de mente y dirección: apartarse del mal hacia lo bueno.',
    'bienaventurado': 'Profundamente favorecido más allá de circunstancias pasajeras.',
    'humilde': 'Conciencia sobria de uno mismo, libre de arrogancia.',
    'verdad': 'Confiabilidad, honestidad y fidelidad a la realidad.',
    'gozo': 'Alegría profunda anclada en sentido y gratitud.',
  },
  conclusionMarkers: const ['por tanto', 'por lo tanto', 'así que'],
  reasonMarkers: const ['porque', 'pues'],
  contrastMarkers: const ['pero', 'mas', 'sin embargo'],
  cueConclusion:
      'Inicia con un marcador de conclusión ("por tanto"), conectando con el argumento anterior.',
  cueReason:
      'Incluye un marcador de causa ("porque"/"pues"), indicando la base de lo afirmado.',
  cueContrast:
      'Una palabra de contraste ("pero"/"sin embargo") señala un cambio importante de perspectiva.',
  cueQuestion:
      'Al formular una pregunta, invita al lector a detenerse y examinar sus propias suposiciones.',
  cuePrevVerse: (n) =>
      'Lee junto con el versículo $n para captar mejor el flujo y contexto inmediato.',
  explainLead: (book, chapter, summary) =>
      'En $book $chapter, este pasaje $summary',
  explainSecondary: (t) => ', conectando también con ${t.toLowerCase()}',
  explainTerms: (terms) =>
      ' Prestar atención a $terms ayuda a profundizar en el énfasis central de la frase.',
  andWord: 'y',
  reflectionExtra:
      '¿Qué palabra o frase resalta más para ti aquí y por qué importa hoy?',
  prayerBuilder: (ref, primary, secondary) =>
      'Señor, gracias por el recordatorio en $ref. Por favor, $primary'
      '${secondary != null ? ', y $secondary' : ''}. '
      'Ayúdame a llevar esta verdad con serenidad a mis palabras y decisiones hoy. Amén.',
  genreContextBuilder: (index, name, standardCanon) {
    if (!standardCanon) {
      return 'Lee $name dentro del flujo del capítulo, observando repeticiones, tono y contexto.';
    }
    if (index <= 4) {
      return '$name pertenece al Pentateuco (Torá): relatos fundacionales, pactos y leyes de Israel.';
    }
    if (index <= 16) {
      return '$name es un libro histórico que sigue decisiones humanas, liderazgo y fidelidad a lo largo del tiempo.';
    }
    if (index <= 21) {
      return '$name es literatura poética y sapiencial que invita a meditar con calma en sus imágenes.';
    }
    if (index <= 26) {
      return '$name es un profeta mayor que llama a la integridad y apunta a una esperanza duradera.';
    }
    if (index <= 38) {
      return '$name es un profeta menor con mensajes breves que unen justicia cotidiana y fidelidad.';
    }
    if (index <= 42) {
      return '$name es un Evangelio que narra la vida, enseñanzas, compasión, muerte y resurrección de Jesús.';
    }
    if (index == 43) {
      return 'Hechos registra la expansión de la iglesia primitiva mediante oración, valentía y comunidad.';
    }
    if (index <= 56) {
      return '$name es una epístola paulina escrita para responder preguntas reales de una comunidad cristiana.';
    }
    if (index <= 64) {
      return '$name es una epístola general que anima a perseverar con fidelidad en la vida diaria.';
    }
    return '$name es profecía apocalíptica que usa símbolos para asegurar que la esperanza y la justicia prevalecen.';
  },
  fallbackThemeIndices: const [3, 0],
);

// ---------------------------------------------------------------------------
// PORTUGUESE (pt)
// ---------------------------------------------------------------------------
final AiLocalePack _ptPack = AiLocalePack(
  code: 'pt',
  labels: const SQriptureInsightLabels(
    badge: 'INSIGHT DE IA',
    copiedSnackbar: 'Insight copiado para a área de transferência',
    copyTooltip: 'Copiar insight',
    explanationHeader: 'EXPLICAÇÃO E CONTEXTO',
    wordStudyHeader: 'ESTUDO DE PALAVRAS-CHAVE',
    reflectionHeader: 'PERGUNTAS DE REFLEXÃO',
    prayerHeader: 'INÍCIO DE ORAÇÃO',
    relatedHeader: 'PASSAGENS RELACIONADAS',
    shareSubtitle: 'Insight Offline',
    shareThemes: 'Temas',
    shareContext: 'Contexto',
    shareExplanation: 'Explicação',
    shareKeyTerms: 'Termos-chave',
    shareReflection: 'Perguntas de reflexão',
    sharePrayer: 'Oração',
  ),
  themes: const [
    AiThemeSpec(
      name: 'Fé e Confiança',
      keywords: [
        'fé', 'fe', 'crer', 'crê', 'confiança', 'confiar', 'esperança',
        'fiel', 'promessa', 'prometeu',
      ],
      summary: 'convida a confiar em Deus além do que é imediatamente visível',
      question:
          'Em que área da sua vida você é convidado hoje a confiar em vez de controlar o resultado?',
      prayerLine: 'fortalece a minha confiança quando o caminho parecer incerto',
    ),
    AiThemeSpec(
      name: 'Amor e Compaixão',
      keywords: [
        'amor', 'ama', 'amado', 'bondade', 'compaixão', 'misericórdia',
        'irmão', 'próximo', 'coração',
      ],
      summary: 'destaca o amor ativo e compassivo em relação aos outros',
      question:
          'A quem você pode demonstrar bondade ou paciência prática nesta semana?',
      prayerLine: 'ensina-me a amar com paciência, honestidade e cuidado',
    ),
    AiThemeSpec(
      name: 'Paz e Consolo',
      keywords: [
        'paz', 'descanso', 'consolo', 'refúgio', 'ansiedade', 'cansado',
        'fardo', 'pastor', 'lágrimas',
      ],
      summary: 'oferece serenidade e refúgio em tempos de estresse, luto ou incerteza',
      question:
          'Que preocupação ou fardo você pode entregar hoje para descansar por um momento?',
      prayerLine: 'substitui a minha inquietação pela Tua paz firme',
    ),
    AiThemeSpec(
      name: 'Sabedoria e Direção',
      keywords: [
        'sabedoria', 'sábio', 'entendimento', 'conhecimento', 'conselho',
        'caminho', 'luz', 'lâmpada', 'guia', 'verdade', 'ensina',
      ],
      summary: 'aponta para o discernimento cuidadoso em vez da pressa',
      question:
          'Qual decisão à sua frente se beneficiaria de uma pausa para buscar sabedoria?',
      prayerLine: 'dá-me discernimento claro para escolher o que é sábio e verdadeiro',
    ),
    AiThemeSpec(
      name: 'Força e Coragem',
      keywords: [
        'força', 'forte', 'coragem', 'ânimo', 'temor', 'medo', 'perseverar',
        'firme', 'rocha', 'escudo', 'poder', 'vitória',
      ],
      summary: 'encoraja firmeza e coragem diante da oposição ou do cansaço',
      question:
          'Que desafio tenta fazer você recuar e qual seria um passo corajoso possível?',
      prayerLine: 'renova as minhas forças e ajuda-me a permanecer firme com coragem',
    ),
    AiThemeSpec(
      name: 'Perdão e Graça',
      keywords: [
        'perdão', 'perdoar', 'graça', 'misericórdia', 'pecado', 'limpar',
        'restaurar', 'arrepender', 'confessar', 'redenção',
      ],
      summary: 'enfatiza a graça imerecida, a confissão sincera e a liberdade do perdão',
      question:
          'Há alguma mágoa contra si mesmo ou outra pessoa que você está pronto para liberar?',
      prayerLine: 'ajuda-me a receber graça com sinceridade e perdoar livremente',
    ),
    AiThemeSpec(
      name: 'Oração e Louvor',
      keywords: [
        'orar', 'oração', 'louvor', 'louvar', 'cantar', 'adorar',
        'graças', 'glória', 'abençoar', 'bendito', 'clamar', 'alegria',
      ],
      summary: 'mostra como transformar momentos comuns em oração, gratidão e louvor',
      question:
          'Pelo que você pode agradecer a Deus hoje antes de pedir algo novo?',
      prayerLine: 'mantém o meu coração atento, grato e pronto para orar',
    ),
    AiThemeSpec(
      name: 'Justiça e Integridade',
      keywords: [
        'justiça', 'justo', 'reto', 'honesto', 'verdade', 'pobre',
        'oprimido', 'viúva', 'órfão', 'lei', 'mandamento', 'obedecer',
      ],
      summary: 'conecta integridade interior com justiça e cuidado pelos vulneráveis',
      question:
          'Onde as suas palavras e atitudes precisam se alinhar melhor com o que é certo?',
      prayerLine: 'molda o meu caráter para a honestidade, humildade e justiça',
    ),
    AiThemeSpec(
      name: 'Humildade e Serviço',
      keywords: [
        'humilde', 'humildade', 'servir', 'servo', 'manso', 'orgulho',
        'dar', 'generoso', 'ajudar', 'obra',
      ],
      summary: 'lembra que a verdadeira grandeza está no serviço humilde',
      question:
          'Que pequeno ato de serviço você pode fazer hoje sem buscar reconhecimento?',
      prayerLine: 'mantém-me humilde e disposto a servir onde houver necessidade',
    ),
    AiThemeSpec(
      name: 'Salvação e Nova Vida',
      keywords: [
        'salvação', 'salvar', 'salvador', 'eterno', 'vida', 'cruz',
        'sangue', 'ressurreição', 'novo', 'espírito', 'céu', 'reino',
        'aliança', 'cristo', 'jesus',
      ],
      summary: 'concentra-se na renovação, libertação e promessa de nova vida',
      question:
          'Como lembrar a promessa de renovação muda a forma como você vê esta estação?',
      prayerLine: 'lembra-me todos os dias da esperança e da nova vida prometidas aqui',
    ),
    AiThemeSpec(
      name: 'Criação e Provisão',
      keywords: [
        'terra', 'céu', 'sol', 'lua', 'estrelas', 'mar', 'água', 'pão',
        'alimento', 'colheita', 'semente', 'fruto', 'criou', 'criador',
      ],
      summary: 'chama a atenção para a criatividade de Deus e sua provisão diária',
      question:
          'Onde você percebe hoje um pequeno sinal de provisão ou beleza na rotina?',
      prayerLine: 'abre os meus olhos para reconhecer a Tua provisão nas coisas simples',
    ),
  ],
  lexicon: const {
    'graça': 'Favor imerecido oferecido gratuitamente, não conquistado.',
    'misericórdia': 'Compaixão ativa e ajuda concedida a quem precisa.',
    'paz': 'Shalom — integridade, harmonia e bem-estar firme.',
    'justiça': 'Viver corretamente diante de Deus e agir de forma justa com os outros.',
    'aliança': 'Um vínculo solene baseado em fidelidade e promessas mútuas.',
    'fé': 'Confiança ativa e leal expressa na maneira de viver.',
    'esperança': 'Expectativa firme enraizada em promessa.',
    'sabedoria': 'Habilidade prática para viver bem e escolher com prudência.',
    'pastor': 'Imagem de cuidado atento, proteção, direção e provisão.',
    'luz': 'Metáfora de clareza, verdade, bondade e vida vencendo as trevas.',
    'coração': 'Centro da mente, vontade, emoções e intenções.',
    'espírito': 'Sopro ou presença vivificante que fortalece a fé.',
    'glória': 'Honra e esplendor visível de valor supremo.',
    'salvação': 'Resgate, cura e restauração à plenitude.',
    'arrepender': 'Mudança de mente e direção, afastando-se do mal para o bem.',
    'bem-aventurado': 'Profundamente abençoado além das circunstâncias momentâneas.',
    'humilde': 'Consciência equilibrada de si mesmo, livre de arrogância.',
    'verdade': 'Confiabilidade, honestidade e fidelidade à realidade.',
    'alegria': 'Contentamento profundo ancorado em sentido e gratidão.',
  },
  conclusionMarkers: const ['portanto', 'logo', 'assim'],
  reasonMarkers: const ['porque', 'pois'],
  contrastMarkers: const ['mas', 'porém', 'contudo'],
  cueConclusion:
      'Inicia com um marcador de conclusão ("portanto"), ligando-se ao argumento anterior.',
  cueReason:
      'Inclui um marcador de razão ("porque"/"pois"), explicando a base do que foi dito.',
  cueContrast:
      'Uma palavra de contraste ("mas"/"porém") indica uma mudança importante de perspectiva.',
  cueQuestion:
      'Por usar uma pergunta, convida o leitor a parar e examinar suas próprias suposições.',
  cuePrevVerse: (n) =>
      'Leia junto com o versículo $n para perceber melhor o fluxo e o contexto imediato.',
  explainLead: (book, chapter, summary) =>
      'Em $book $chapter, esta passagem $summary',
  explainSecondary: (t) => ', conectando-se também a ${t.toLowerCase()}',
  explainTerms: (terms) =>
      ' Observar $terms ajuda a compreender a ênfase central da frase.',
  andWord: 'e',
  reflectionExtra:
      'Qual palavra ou frase mais se destaca para você aqui e por que isso importa hoje?',
  prayerBuilder: (ref, primary, secondary) =>
      'Senhor, obrigado pelo lembrete em $ref. Por favor, $primary'
      '${secondary != null ? ', e $secondary' : ''}. '
      'Ajuda-me a levar esta verdade com mansidão para as minhas palavras e decisões hoje. Amém.',
  genreContextBuilder: (index, name, standardCanon) {
    if (!standardCanon) {
      return 'Leia $name dentro do fluxo do capítulo, observando repetições, tom e contexto.';
    }
    if (index <= 4) {
      return '$name pertence ao Pentateuco (Torá): narrativas fundacionais, alianças e leis de Israel.';
    }
    if (index <= 16) {
      return '$name é um livro histórico que acompanha escolhas humanas, liderança e fidelidade.';
    }
    if (index <= 21) {
      return '$name é literatura poética e sapiencial, feita para ser meditada com calma.';
    }
    if (index <= 26) {
      return '$name é um profeta maior que chama à integridade e aponta para uma esperança duradoura.';
    }
    if (index <= 38) {
      return '$name é um profeta menor com mensagens breves ligando justiça e fidelidade.';
    }
    if (index <= 42) {
      return '$name é um Evangelho que retrata a vida, os ensinos, a morte e a ressurreição de Jesus.';
    }
    if (index == 43) {
      return 'Atos registra a igreja primitiva se espalhando com oração, coragem e comunhão.';
    }
    if (index <= 56) {
      return '$name é uma epístola paulina escrita para responder questões reais de uma comunidade cristã.';
    }
    if (index <= 64) {
      return '$name é uma epístola geral que encoraja a perseverar com fidelidade no dia a dia.';
    }
    return '$name é profecia apocalíptica usando símbolos para afirmar que a esperança e a justiça vencem.';
  },
  fallbackThemeIndices: const [3, 0],
);
