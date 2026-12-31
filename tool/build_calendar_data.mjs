// Builds assets/data/calendar.json: the single source of truth that BOTH the
// Flutter app and the native Android widgets read. Edit names here, then run:
//   node tool/build_calendar_data.mjs
import fs from 'node:fs';
const L = (am, om, ti, en) => ({ am, om, ti, en });
const zip = (am, om, ti, en) => ({ am, om, ti, en });

const months = zip(
  ['መስከረም','ጥቅምት','ኅዳር','ታኅሣሥ','ጥር','የካቲት','መጋቢት','ሚያዝያ','ግንቦት','ሰኔ','ሐምሌ','ነሐሴ','ጳጉሜን'],
  ['Fulbaana','Onkololeessa','Sadaasa','Muddee','Amajjii','Guraandhala','Bitootessa','Eebla','Caamsaa','Waxabajjii','Adoolessa','Hagayya','Qaammee'],
  ['መስከረም','ጥቅምቲ','ሕዳር','ታሕሳስ','ጥሪ','ለካቲት','መጋቢት','ሚያዝያ','ግንቦት','ሰነ','ሓምለ','ነሓሰ','ጳጉሜን'],
  ['Meskerem','Tikimt','Hidar','Tahsas','Tir','Yekatit','Megabit','Miyazya','Ginbot','Sene','Hamle','Nehase','Pagume']);
const enG = ['January','February','March','April','May','June','July','August','September','October','November','December'];
const amG = ['ጃንዋሪ','ፌብሩዋሪ','ማርች','ኤፕሪል','ሜይ','ጁን','ጁላይ','ኦገስት','ሴፕቴምበር','ኦክቶበር','ኖቬምበር','ዲሴምበር'];
const gregorianMonths = zip(amG, enG, amG, enG);
const hijriEn = ['Muharram','Safar','Rabi al-Awwal','Rabi al-Thani','Jumada al-Ula','Jumada al-Akhira','Rajab','Shaʼban','Ramadan','Shawwal','Dhu al-Qaʼda','Dhu al-Hijja'];
const hijriAm = ['ሙሐረም','ሰፈር','ረቢዑል አወል','ረቢዑ ሣኒ','ጁማደል ኡላ','ጁማደል አኺራ','ረጀብ','ሻዕባን','ረመዳን','ሸዋል','ዙልቃዕዳ','ዙልሒጃ'];
const hijriMonths = zip(hijriAm, hijriEn, hijriAm, hijriEn);
const weekdays = zip( // Monday first (ISO)
  ['ሰኞ','ማክሰኞ','ረቡዕ','ሐሙስ','ዓርብ','ቅዳሜ','እሑድ'],
  ['Wiixata','Kibxata','Roobii','Kamisa','Jimaata','Sanbata','Dilbata'],
  ['ሰኑይ','ሰሉስ','ረቡዕ','ሓሙስ','ዓርቢ','ቀዳም','ሰንበት'],
  ['Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday']);
const weekdaysShort = zip(
  ['ሰኞ','ማክ','ረቡ','ሐሙ','ዓር','ቅዳ','እሑ'],
  ['Wix','Kib','Rob','Kam','Jim','San','Dil'],
  ['ሰኑ','ሰሉ','ረቡ','ሓሙ','ዓር','ቀዳ','ሰን'],
  ['Mon','Tue','Wed','Thu','Fri','Sat','Sun']);
// Ethiopian clock: index 0 = 06:00-12:00, 1 = 12:00-18:00, 2 = 18:00-24:00, 3 = 00:00-06:00
const periods = zip(
  ['ጠዋት','ከሰዓት','ማታ','ሌሊት'], ['ganama','waaree booda','galgala','halkan'],
  ['ንግሆ','ድሕሪ ቀትሪ','ምሸት','ለይቲ'], ['morning','afternoon','evening','night']);
const evangelists = zip( // index = (5500 + year) % 4
  ['ዘመነ ዮሐንስ','ዘመነ ማቴዎስ','ዘመነ ማርቆስ','ዘመነ ሉቃስ'],
  ['Bara Yohannis','Bara Maatewos','Bara Maarqos','Bara Luqaas'],
  ['ዘመነ ዮሃንስ','ዘመነ ማቴዎስ','ዘመነ ማርቆስ','ዘመነ ሉቃስ'],
  ['Year of John','Year of Matthew','Year of Mark','Year of Luke']);

// 13 months, 13 colours: each drawn from what that month looks or feels like.
const monthColors = ['#F2B705','#9BA01F','#E08A1E','#3D7DCA','#12A5A0','#C8313A','#8256B8','#E2567A','#EE6A2C','#5364B5','#1F8565','#57A63E','#A5479E'];

// 13 woven tibeb motifs. Each is a quarter tile (5 rows x 7 columns) mirrored
// both ways into a 9 x 12 repeat. 1 = month colour, 2 = tint, 3 = ink.
const tibeb = [
  ['2.....1','.2...11','..2.1.1','...1.31','2.1.133'],
  ['1.....2','11...2.','.11.2..','2.113..','.2.1133'],
  ['1..2..1','.1..211','..1.131','2..1331','.2.1313'],
  ['..1...1','.1.1.12','1...12.','.2.12.3','2.12.33'],
  ['1.....2','.1...2.','1.1.2.1','.1.1.13','1.1.133'],
  ['11..1..','1..1.1.','..1.3.1','.1.3.31','1.3.133'],
  ['2..1..2','..111..','.11.11.','11.3.11','1.333.1'],
  ['.2...1.','2...111','...11.1','.211.3.','211.333'],
  ['1...1..','.1.1.1.','2.1.3.1','.1.3.3.','1.3.1.3'],
  ['1.1.1.1','.2...2.','1.111.1','..1.1.3','1.1.133'],
  ['....1.1','...1.1.','2.1.1.3','.2.1.33','2.1.331'],
  ['1..1..1','.11.11.','.1.2.1.','1.2.2.3','..2.233'],
  ['2.1.2.1','.1.2.1.','1.2.1.3','.2.1.3.','2.1.3.1'],
];

const O='orthodox', I='islamic', N='national', C='cultural';
const fixed=(m,d)=>({rule:'fixed',m,d}), easter=o=>({rule:'easter',offset:o}), hijri=(m,d)=>({rule:'hijri',m,d});
const H=(id,cat,pub,rule,name,greet,about)=>({id,cat,public:!!pub,...rule,name,...(greet?{greet}:{}),...(about?{about}:{})});
const holidays=[
  H('enkutatash',N,1,fixed(1,1),L('እንቁጣጣሽ (አዲስ ዓመት)','Ayyaana Waggaa Haaraa','ቅዱስ ዮሃንስ (ሓድሽ ዓመት)','Enkutatash (New Year)'),
    L('እንኳን ለአዲሱ ዓመት በሰላም አደረሳችሁ!','Baga Waggaa Haaraa nagaan geessan!','እንቋዕ ናብ ሓድሽ ዓመት ብሰላም ኣብጸሓኩም!','Happy Ethiopian New Year!'),
    L('ክረምት አልፎ አደይ አበባ የሚፈካበት የዓመቱ መጀመሪያ።',null,null,'The rains end, adey abeba daisies bloom, and the year begins.')),
  H('demera',O,0,fixed(1,16),L('ደመራ','Dameeraa','ደመራ','Demera (Meskel Eve)')),
  H('meskel',O,1,fixed(1,17),L('መስቀል','Ayyaana Masqalaa','መስቀል','Meskel'),
    L('እንኳን ለመስቀል በዓል በሰላም አደረሳችሁ!','Baga Ayyaana Masqalaa nagaan geessan!','እንቋዕ ናብ በዓል መስቀል ብሰላም ኣብጸሓኩም!','Happy Meskel!'),
    L('ንግሥት እሌኒ እውነተኛውን መስቀል ያገኘችበት መታሰቢያ።',null,null,'Marks the finding of the True Cross by Queen Helena.')),
  H('irreecha',C,0,{rule:'irreecha'},L('ኢሬቻ','Irreecha','ኢሬቻ','Irreecha'),
    L('እንኳን ለኢሬቻ በዓል በሰላም አደረሳችሁ!','Baga Ayyaana Irreechaa nagaan geessan!','እንቋዕ ናብ በዓል ኢሬቻ ብሰላም ኣብጸሓኩም!','Happy Irreecha!'),
    L('የኦሮሞ ሕዝብ የምስጋና በዓል፤ በሆራ አርሰዲ ይከበራል።',null,null,'The Oromo thanksgiving, celebrated at Hora Arsadi in Bishoftu.')),
  H('tsion',O,0,fixed(3,21),L('ኅዳር ጽዮን','Tsiyoon Maariyaam','ሕዳር ጽዮን','Hidar Tsion (Axum Tsion)')),
  H('nnp',N,0,fixed(3,29),L('የብሔር ብሔረሰቦች ቀን','Guyyaa Sabaaf Sablammootaa','መዓልቲ ብሄር ብሄረሰባት','Nations, Nationalities and Peoples’ Day')),
  H('kulubi',O,0,fixed(4,19),L('ቁልቢ ገብርኤል','Qulubbii Gabri’el','ቁልቢ ገብርኤል','Kulubi Gabriel')),
  H('genna',O,1,{rule:'genna'},L('ገና (ልደት)','Ayyaana Qillee','ልደት','Genna (Christmas)'),
    L('እንኳን ለብርሃነ ልደቱ በሰላም አደረሳችሁ!','Baga Ayyaana Qillee nagaan geessan!','እንቋዕ ናብ በዓል ልደት ብሰላም ኣብጸሓኩም!','Merry Genna!'),
    L('የኢየሱስ ክርስቶስ ልደት፤ የገና ጨዋታ ቀን።',null,null,'The Nativity, and the day of the hockey-like game that shares its name.')),
  H('ketera',O,0,fixed(5,10),L('ከተራ','Katara','ከተራ','Ketera (Timket Eve)')),
  H('timket',O,1,fixed(5,11),L('ጥምቀት','Ayyaana Cuuphaa','ጥምቀት','Timket (Epiphany)'),
    L('እንኳን ለብርሃነ ጥምቀቱ በሰላም አደረሳችሁ!','Baga Ayyaana Cuuphaa nagaan geessan!','እንቋዕ ናብ በዓል ጥምቀት ብሰላም ኣብጸሓኩም!','Happy Timket!'),
    L('የኢየሱስ ክርስቶስ ጥምቀት መታሰቢያ፤ ታቦታት ወደ ጥምቀተ ባሕር ይወርዳሉ።',null,null,'Commemorates the baptism of Christ, with tabots carried to the water.')),
  H('cana',O,0,fixed(5,12),L('ቃና ዘገሊላ','Qaanaa','ቃና ዘገሊላ','Cana of Galilee')),
  H('martyrs',N,0,fixed(6,12),L('የሰማዕታት ቀን','Guyyaa Wareegamtootaa','መዓልቲ ሰማእታት','Martyrs’ Day')),
  H('adwa',N,1,fixed(6,23),L('የዓድዋ ድል በዓል','Injifannoo Adwaa','በዓል ዓወት ዓድዋ','Adwa Victory Day'),
    L('እንኳን ለዓድዋ ድል በዓል አደረሳችሁ!','Baga Guyyaa Injifannoo Adwaa geessan!','እንቋዕ ናብ በዓል ዓወት ዓድዋ ኣብጸሓኩም!','Happy Adwa Victory Day!'),
    L('በ1888 ዓ.ም. ኢትዮጵያ ወራሪውን የጣሊያን ጦር ድል ያደረገችበት ቀን።',null,null,'In 1896 Ethiopia defeated the invading Italian army at Adwa.')),
  H('nineveh',O,0,easter(-69),L('ጾመ ነነዌ','Sooma Nanawwee','ጾመ ነነዌ','Fast of Nineveh')),
  H('abiytsom',O,0,easter(-55),L('ዐቢይ ጾም','Sooma Guddaa','ዓቢይ ጾም','Great Lent begins')),
  H('debrezeit',O,0,easter(-28),L('ደብረ ዘይት','Dabra Zayit','ደብረ ዘይት','Debre Zeit')),
  H('hosanna',O,0,easter(-7),L('ሆሣዕና','Hosaa’inaa','ሆሳእና','Hosanna (Palm Sunday)')),
  H('siklet',O,1,easter(-2),L('ስቅለት','Fannoo','ስቅለት','Siklet (Good Friday)')),
  H('fasika',O,1,easter(0),L('ፋሲካ (ትንሣኤ)','Ayyaana Faasikaa','ፋሲካ (ትንሳኤ)','Fasika (Easter)'),
    L('እንኳን ለብርሃነ ትንሣኤው በሰላም አደረሳችሁ!','Baga Ayyaana Faasikaa nagaan geessan!','እንቋዕ ናብ በዓል ትንሳኤ ብሰላም ኣብጸሓኩም!','Happy Fasika!'),
    L('የክርስቶስ ትንሣኤ፤ የ55 ቀን ጾም የሚፈታበት።',null,null,'The Resurrection, ending the 55-day fast.')),
  H('labour',N,1,fixed(8,23),L('የሠራተኞች ቀን','Guyyaa Hojjettootaa','መዓልቲ ሰራሕተኛታት','Labour Day')),
  H('patriots',N,1,fixed(8,27),L('የአርበኞች ድል ቀን','Guyyaa Injifannoo Arbanyootaa','መዓልቲ ዓወት ሓርበኛታት','Patriots’ Victory Day'),
    L('እንኳን ለአርበኞች የድል በዓል አደረሳችሁ!','Baga Guyyaa Injifannoo Arbanyootaa geessan!','እንቋዕ ናብ መዓልቲ ዓወት ሓርበኛታት ኣብጸሓኩም!','Happy Patriots’ Victory Day!'),
    L('በ1933 ዓ.ም. ኢትዮጵያ ከፋሽስት ወረራ ነጻ የወጣችበት።',null,null,'Marks the 1941 liberation from Fascist occupation.')),
  H('lideta',O,0,fixed(9,1),L('ልደታ ለማርያም','Lidataa Maariyaam','ልደታ ንማርያም','Lideta Maryam')),
  H('rikbe',O,0,easter(24),L('ርክበ ካህናት','Rikba Kaahinaat','ርክበ ካህናት','Rikbe Kahnat')),
  H('erget',O,0,easter(39),L('ዕርገት','Irgat','ዕርገት','Erget (Ascension)')),
  H('peraklitos',O,0,easter(49),L('ጰራቅሊጦስ','Phaaraaqlixoos','ጰራቅሊጦስ','Peraklitos (Pentecost)')),
  H('hawaryat',O,0,easter(50),L('ጾመ ሐዋርያት','Sooma Ergamootaa','ጾመ ሓዋርያት','Fast of the Apostles')),
  H('hamlegabriel',O,0,fixed(11,19),L('ሐምሌ ገብርኤል','Gabri’el Adoolessaa','ሓምለ ገብርኤል','Hamle Gabriel')),
  H('buhe',O,0,fixed(12,13),L('ቡሄ (ደብረ ታቦር)','Buhee','ቡሄ','Buhe (Transfiguration)'),
    L('እንኳን ለቡሄ በዓል በሰላም አደረሳችሁ!','Baga Ayyaana Buhee nagaan geessan!','እንቋዕ ናብ በዓል ቡሄ ብሰላም ኣብጸሓኩም!','Happy Buhe!'),
    L('ልጆች ሆያ ሆዬ የሚጨፍሩበት፣ ችቦ የሚበራበት ቀን።',null,null,'Children sing Hoya Hoye door to door and torches are lit.')),
  H('filseta',O,0,fixed(12,16),L('ፍልሰታ ለማርያም · አሸንዳ','Filsataa','ፍልሰታ · ኣሸንዳ','Filseta · Ashenda'),
    L('እንኳን ለፍልሰታ ለማርያም በዓል በሰላም አደረሳችሁ!','Baga Ayyaana Filsataa nagaan geessan!','እንቋዕ ናብ በዓል ኣሸንዳ ብሰላም ኣብጸሓኩም!','Happy Filseta and Ashenda!'),
    L('የእመቤታችን ዕርገት፤ በትግራይና በአካባቢው አሸንዳ ይከበራል።',null,null,'The Assumption of Mary; girls celebrate Ashenda across the north.')),
  H('hijrinew',I,0,hijri(1,1),L('የሒጅራ አዲስ ዓመት','Waggaa Haaraa Hijiraa','ሓድሽ ዓመት ሂጅራ','Islamic New Year')),
  H('ashura',I,0,hijri(1,10),L('ዓሹራ','Aashuuraa','ዓሹራ','Ashura')),
  H('mawlid',I,1,hijri(3,12),L('መውሊድ','Mawlida','መውሊድ','Mawlid'),
    L('እንኳን ለመውሊድ በዓል በሰላም አደረሳችሁ!','Baga Ayyaana Mawlidaa nagaan geessan!','እንቋዕ ናብ በዓል መውሊድ ብሰላም ኣብጸሓኩም!','Mawlid Mubarak!'),
    L('የነቢዩ ሙሐመድ (ሰ.ዐ.ወ) ልደት።',null,null,'The birthday of the Prophet Muhammad.')),
  H('ramadan',I,0,hijri(9,1),L('ረመዳን','Ramadaana','ረመዳን','Ramadan begins'),
    L('ረመዳን ሙባረክ!','Ramadaana Mubaarak!','ረመዳን ሙባረክ!','Ramadan Mubarak!')),
  H('eidfitr',I,1,hijri(10,1),L('ዒድ አል ፈጥር','Iid Al-Faxir','ዒድ ኣል ፈጥር','Eid al-Fitr'),
    L('ዒድ ሙባረክ!','Iid Mubaarak!','ዒድ ሙባረክ!','Eid Mubarak!'),
    L('የረመዳን ጾም የሚፈታበት በዓል።',null,null,'The feast that ends the month of Ramadan.')),
  H('arafa',I,0,hijri(12,9),L('የዐረፋ ቀን','Guyyaa Arafaa','መዓልቲ ዓረፋ','Day of Arafah')),
  H('eidadha',I,1,hijri(12,10),L('ዒድ አል አድሓ (ዐረፋ)','Iid Al-Adhaa (Arafaa)','ዒድ ኣል ኣድሓ (ዓረፋ)','Eid al-Adha (Arefa)'),
    L('ዒድ አል አድሓ ሙባረክ!','Iid Al-Adhaa Mubaarak!','ዒድ ኣል ኣድሓ ሙባረክ!','Eid al-Adha Mubarak!'),
    L('የመሥዋዕት በዓል።',null,null,'The Feast of Sacrifice.')),
];

const S=(am,en)=>({am,en});
const saints=[ // monthly commemorations, day 1..30
  S('ልደታ ለማርያም','Lideta Maryam'),S('ቅዱስ ታዴዎስ','St Thaddeus'),S('በዓታ ለማርያም','Beata Maryam'),S('ዮሐንስ ወልደ ነጎድጓድ','John, Son of Thunder'),
  S('አቡነ ገብረ መንፈስ ቅዱስ · ጴጥሮስ ወጳውሎስ','Abune Gebre Menfes Kidus · Peter and Paul'),S('ኢየሱስ · ቁስቋም','Iyesus · Kuskuam'),S('ቅድስት ሥላሴ','Holy Trinity'),
  S('አባ ኪሮስ · አርባዕቱ እንስሳ','Abba Kiros · Four Living Creatures'),S('ቅዱስ ቶማስ','St Thomas'),S('ቅዱስ መስቀል','Holy Cross'),S('ሐና ወኢያቄም','Hanna and Iyakem'),
  S('ቅዱስ ሚካኤል','St Michael'),S('እግዚአብሔር አብ','God the Father'),S('አቡነ አረጋዊ · ገብረ ክርስቶስ','Abune Aregawi · Gebre Kristos'),S('ቅዱስ ቂርቆስ','St Kirkos'),
  S('ኪዳነ ምሕረት','Kidane Mihret'),S('ቅዱስ እስጢፋኖስ','St Stephen'),S('አቡነ ኤዎስጣቴዎስ','Abune Ewostatewos'),S('ቅዱስ ገብርኤል','St Gabriel'),
  S('ሕንጸተ ቤተ ክርስቲያን','Building of the Church'),S('እመቤታችን ማርያም','St Mary'),S('ቅዱስ ዑራኤል','St Urael'),S('ቅዱስ ጊዮርጊስ','St George'),
  S('አቡነ ተክለ ሃይማኖት','Abune Tekle Haymanot'),S('ቅዱስ መርቆሬዎስ','St Mercurius'),S('ቅዱስ ዮሴፍ','St Joseph'),S('መድኃኔ ዓለም','Medhane Alem (Saviour)'),
  S('አማኑኤል','Amanuel'),S('በዓለ ወልድ','Bale Wold'),S('ቅዱስ ማርቆስ','St Mark')];
const fasts={
  nineveh:L('ጾመ ነነዌ','Sooma Nanawwee','ጾመ ነነዌ','Fast of Nineveh'), lent:L('ዐቢይ ጾም','Sooma Guddaa','ዓቢይ ጾም','Great Lent'),
  apostles:L('ጾመ ሐዋርያት','Sooma Ergamootaa','ጾመ ሓዋርያት','Fast of the Apostles'), filseta:L('ጾመ ፍልሰታ','Sooma Filsataa','ጾመ ፍልሰታ','Fast of Filseta'),
  nativity:L('ጾመ ነቢያት','Sooma Raajotaa','ጾመ ነቢያት','Prophets’ Fast'), gahad:L('ገሃድ','Gahaad','ገሃድ','Gahad'),
  weekly:L('የረቡዕና ዓርብ ጾም','Sooma Roobii fi Jimaataa','ጾመ ረቡዕን ዓርብን','Wednesday and Friday fast'), ramadan:L('ረመዳን','Ramadaana','ረመዳን','Ramadan')};
// Short words the native widgets draw.
const ui={
  week:L('ሳምንት','Torban','ሰሙን','WEEK'), today:L('ዛሬ','Har’a','ሎሚ','Today'), tomorrow:L('ነገ','Bor','ጽባሕ','Tomorrow'), days:L('{n} ቀን','guyyaa {n}','{n} መዓልቲ','{n} days'), sampleEvent:L('የሰላም ልደት','Guyyaa dhaloota Caaltuu','ልደት ሰላም','Selam’s birthday'),
  daysLeft:L('ቀን ቀርቶታል','guyyaatu hafe','መዓልቲ ተሪፉ','days to go'), dayOf:L('ቀን {a} ከ {b}','Guyyaa {a} / {b}','መዓልቲ {a} ካብ {b}','Day {a} of {b}'),
  noFast:L('ዛሬ ጾም የለም','Har’a soomni hin jiru','ሎሚ ጾም የለን','No fast today'), nextFast:L('ቀጣይ ጾም','Sooma itti aanu','ቀጻሊ ጾም','Next fast'),
  upcoming:L('በቅርቡ','Dhihootti','ቀረባ','Coming up'), noEvents:L('ምንም ዝግጅት የለም','Sagantaan hin jiru','ዝኾነ መደብ የለን','Nothing planned'),
  addEvent:L('በመተግበሪያው ውስጥ ቀን ይምረጡ','App keessatti guyyaa filadhu','ኣብቲ መተግበሪ መዓልቲ ምረጹ','Pin an event in the app'),
  ec:L('ዓ.ም.','A.L.I','ዓ.ም.','E.C.'), yearLeft:L('ቀን ይቀራል','guyyaatu hafe','መዓልቲ ይተርፍ','days left'),
  reminder:L('ማስታወሻ','Yaadachiisa','መዘኻኸሪ','Reminder')};

// Umm al-Qura month lengths AH 1400-1500 from ICU: bit i set = month i+1 has 30 days.
const hf=new Intl.DateTimeFormat('en-u-ca-islamic-umalqura-nu-latn',{timeZone:'UTC',year:'numeric',month:'numeric',day:'numeric'});
const hp=t=>{const p=Object.fromEntries(hf.formatToParts(new Date(t)).map(x=>[x.type,x.value]));return [+p.year,+p.month,+p.day]};
const DAY=864e5; let t=Date.UTC(1979,10,1); while(!(hp(t)[0]===1400&&hp(t)[1]===1&&hp(t)[2]===1)) t+=DAY;
const startJdn=t/DAY+2440588, masks=[];
for(let y=1400;y<=1500;y++){let mask=0;for(let m=1;m<=12;m++){const is30=hp(t+29*DAY)[2]===30;if(is30)mask|=1<<(m-1);t+=(is30?30:29)*DAY;}masks.push(mask);}

const out={languages:['am','om','ti','en'],months,gregorianMonths,hijriMonths,weekdays,weekdaysShort,periods,evangelists,monthColors,tibeb,holidays,saints,fasts,ui,
  hijriTable:{firstYear:1400,startJdn,masks}};
fs.writeFileSync('assets/data/calendar.json',JSON.stringify(out,null,1).replace(/\n {3,}/g,' '));

// Independent fixtures from ICU so the engines are checked against someone else's maths.
const ef=new Intl.DateTimeFormat('en-u-ca-ethiopic-nu-latn',{timeZone:'UTC',year:'numeric',month:'numeric',day:'numeric'});
const rows=[];for(let d=Date.UTC(1900,0,1);d<Date.UTC(2100,0,1);d+=DAY*97){const p=Object.fromEntries(ef.formatToParts(new Date(d)).map(x=>[x.type,x.value]));
  const g=new Date(d);const hy=d>=Date.UTC(1980,0,1)&&d<Date.UTC(2076,0,1)?hp(d):null;rows.push([g.getUTCFullYear(),g.getUTCMonth()+1,g.getUTCDate(),+p.year,+p.month,+p.day,...(hy||[])]);}
fs.writeFileSync('test/fixtures/icu_dates.json',JSON.stringify(rows));
console.log('hijri start jdn',startJdn,'rows',rows.length,'holidays',holidays.length, rows.at(-1));
