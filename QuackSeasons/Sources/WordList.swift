/// `MM-DD|word|say|part|meaning|example`
let wordList = """
01-01|auspicious|aw-SPISH-us|adjective|Promising success. The Romans looked for such signs in the flight of birds.|A pigeon sneezed at midnight, and Quack took it as an auspicious start to the year.
01-02|procrastinate|proh-KRASS-tih-nayt|verb|To put off until later what ought to be done now.|Quack has promised to explain why he procrastinates, and he will.
01-03|mitigate|MIT-ih-gayt|verb|To make something less severe or less harmful.|To mitigate the risk of falling out of bed, Quack sleeps underneath it.
01-04|espouse|ih-SPOWZ|verb|To take up and support a belief or a cause.|Quack espouses the simple life, and has three assistants to help him live it.
01-05|heuristic|hyoo-RISS-tik|noun|A rule of thumb that usually gives a good enough answer.|Quack’s heuristic for choosing a lineup is to join the one with the fewest geese.
01-06|nebulous|NEB-yuh-lus|adjective|Hazy, vague and without a clear shape.|Quack has a nebulous plan for the day, involving a ladder and possibly a cake.
01-07|dissonance|DISS-uh-nuns|noun|A clash, as between notes, or between what one believes and what one does.|To avoid cognitive dissonance, Quack calls every slice a small one.
01-08|impetus|IM-pih-tus|noun|The push that gets something moving.|Hunger provided the impetus for Quack’s career in sandwich design.
01-09|onerous|ON-er-us|adjective|Burdensome, and a good deal of trouble to carry out.|Quack gave up the onerous duties of treasurer, along with what was left of the treasury.
01-10|rife|RYF|adjective|Widespread, and usually unwelcome.|The pond was rife with rumour, and Quack had started most of it.
01-11|microcosm|MY-kroh-koz-um|noun|A small thing that has in it all the features of a larger one.|The sandbox is a microcosm of society, as Quack found when his bucket was taxed.
01-12|atrophy|AT-ruh-fee|verb|To waste away from lack of use.|From lack of use, Quack’s French has atrophied to two words, one of which is croissant.
01-13|insouciant|in-SOO-see-unt|adjective|Cheerfully unconcerned about anything at all.|With an insouciant wave, Quack strolled off the dock, which had ended some time ago.
01-14|travesty|TRAV-uh-stee|noun|A poor and insulting imitation of what a thing should be.|“A travesty of justice!” cried Quack, when the other half turned out to be the bigger one.
01-15|ennui|on-WEE|noun|A weary boredom that comes of having nothing to care about.|Overcome by ennui, Quack gazed out at the rain until somebody mentioned lunch.
01-16|winsome|WIN-sum|adjective|Charming in an open, innocent way.|With a winsome smile and no money, Quack was given a table by the window.
01-17|indefatigable|in-dih-FAT-ih-guh-bul|adjective|Never tiring, and never giving up.|Quack is indefatigable in his pursuit of a good night’s rest, and often starts at noon.
01-18|gravitas|GRAV-ih-tahss|noun|Seriousness and dignity that command respect.|A false moustache lends Quack a certain gravitas, until it falls in the soup.
01-19|laconic|luh-KON-ik|adjective|Using very few words to say a thing.|Asked for his views on the new condo tower, Quack was laconic. “Tall,” he said.
01-20|ineffable|in-EF-uh-bul|adjective|Too wonderful to be put into words.|Quack called the sunset ineffable, and then went on about it for forty minutes.
01-21|forbearance|for-BAIR-uns|noun|Patience and self-control when provoked.|With great forbearance, Quack let the toddler finish wearing him.
01-22|gamut|GAM-ut|noun|The complete range of something.|Quack’s moods run the gamut from hungry to asleep.
01-23|sardonic|sar-DON-ik|adjective|Mocking in a dry, scornful way.|“Lovely weather,” said the heron, with a sardonic look at Quack’s inside-out umbrella.
01-24|idiosyncrasy|id-ee-oh-SING-kruh-see|noun|A habit or quirk peculiar to one person.|One of Quack’s idiosyncrasies is to knock before he leaves a room.
01-25|conjecture|kun-JEK-cher|noun|An opinion formed on incomplete evidence.|What became of the trifle is pure conjecture, said Quack, brushing off his front.
01-26|disingenuous|diss-in-JEN-yoo-us|adjective|Not quite sincere, as when pretending to know less than one does.|It was disingenuous of Quack to ask who ate the blueberry pie, with his bill that colour.
01-27|bellwether|BEL-weth-er|noun|Someone or something that shows early which way things are going.|Quack regards the price of a bun as a bellwether for the whole economy.
01-28|upshot|UP-shot|noun|The final result of a discussion or a series of events.|The upshot of the three-hour meeting was that Quack now owns a goat.
01-29|status quo|STAY-tus KWOH|noun|The way things are at present.|As he has only just got comfortable, Quack is in favour of the status quo.
01-30|obviate|OB-vee-ayt|verb|To remove the need for something.|Going to bed in his scarf obviates the need for Quack to dress.
01-31|prerogative|prih-ROG-uh-tiv|noun|A right that belongs to a particular person or rank.|Leaving last is the captain’s prerogative, and Quack quickly appointed a new captain.
02-01|cursory|KUR-suh-ree|adjective|Quick, and not at all thorough.|After a cursory glance at the instructions, Quack had built either a bookcase or a boat.
02-02|extol|ik-STOHL|verb|To praise something highly and at length.|Quack extolled the virtues of an early start from under the blankets.
02-03|acquiesce|ak-wee-ESS|verb|To give in without protest, though not gladly.|In the matter of the bath Quack finally acquiesced, but he kept his hat on.
02-04|reminisce|rem-ih-NISS|verb|To think or talk fondly about old times.|Quack and the snowman reminisced about the summer, though only one of them had seen it.
02-05|capricious|kuh-PRISH-us|adjective|Changing suddenly and for no good reason.|The capricious elevator took Quack to four floors, none of them his.
02-06|assuage|uh-SWAYJ|verb|To make an unpleasant feeling less strong.|To assuage his guilt over the missing tart, Quack sent the baker a crumb and an unsigned apology.
02-07|flummox|FLUM-uks|verb|To baffle somebody completely.|The door marked “Push” flummoxed Quack, who had brought nobody to push.
02-08|vehement|VEE-uh-munt|adjective|Showing strong and forceful feeling.|A vehement denial came from Quack before anybody had asked.
02-09|erudite|AIR-yuh-dyt|adjective|Having or showing deep learning.|In spectacles Quack looks most erudite, provided nobody asks him anything.
02-10|conflate|kun-FLAYT|verb|To treat two different things as though they were one.|It is a mistake to conflate being busy with being useful, says Quack, who is neither.
02-11|magnanimous|mag-NAN-ih-mus|adjective|Generous in spirit, above all to a rival.|Magnanimous in defeat, Quack forgave the snowball, the thrower and the hill.
02-12|impasse|IM-pass|noun|A point in talks where neither side will move.|Quack’s talks with the goose reached an impasse when the goose sat on the agenda.
02-13|ephemeral|ih-FEM-er-ul|adjective|Lasting only a very short time.|Fame is ephemeral, as Quack learned when the bus with his picture on it drove away.
02-14|smitten|SMIT-un|adjective|Completely and helplessly charmed.|Quack was smitten with a teapot in an antique shop window, and called on it daily.
02-15|moribund|MOR-ih-bund|adjective|Nearly finished, or no longer lively or useful.|The moribund chess club was revived by Quack, who replaced the chess with cheese.
02-16|platitude|PLAT-ih-tood|noun|A stale remark offered as though it were wise.|“It is what it is,” said Quack and, being out of platitudes, sat down.
02-17|threadbare|THRED-bair|adjective|Worn thin with long use, and sometimes with love.|Quack is threadbare in one spot, just where people always pick him up.
02-18|deft|DEFT|adjective|Quick, neat and skilful in action.|With one deft movement, Quack pulled off the tablecloth, and the table came too.
02-19|rapport|ruh-POR|noun|An easy, friendly understanding between people.|Quack struck up an instant rapport with the coat check, and was hung up with the others.
02-20|winnow|WIN-oh|verb|To sort through things and keep only the best.|By noon Quack had winnowed the applicants down to three, and the muffins down to none.
02-21|demur|dih-MUR|verb|To object mildly, or hold back from agreeing. Not to be confused with demure.|Offered a third helping, Quack demurred, but he left his plate where it was.
02-22|malleable|MAL-ee-uh-bul|adjective|Easily shaped or influenced.|Being both malleable and polite, Quack takes the shape of whatever chair he is given.
02-23|peruse|puh-ROOZ|verb|To read carefully. Many use it to mean skim, which is nearly the opposite.|Quack perused the menu from the soups to the printer’s name, and ordered toast.
02-24|equanimity|ek-wuh-NIM-ih-tee|noun|Calmness of mind, above all under strain.|Quack took the news with equanimity, and then asked for a quiet room to scream in.
02-25|non sequitur|non SEK-wih-ter|noun|A remark that does not follow from what came before.|“And that is why I own a canoe,” said Quack, in a non sequitur that ended the meeting.
02-26|didactic|dy-DAK-tik|adjective|Meant to teach, and sometimes rather too hard.|Quack’s bedtime stories are somewhat didactic, and one of them ends in a quiz.
02-27|commiserate|kuh-MIZ-uh-rayt|verb|To share in somebody’s sorrow or disappointment.|Quack commiserated with the snowman about the forecast.
02-28|pithy|PITH-ee|adjective|Short, and full of meaning.|The bank sent a pithy reply to Quack’s forty-page letter, and it was “No.”
02-29|anomaly|uh-NOM-uh-lee|noun|Something that does not fit the usual pattern.|Quack regards today as a statistical anomaly, and says that nothing eaten on it counts.
03-01|quixotic|kwik-SOT-ik|adjective|Nobly and impractically romantic, like Don Quixote.|Quack set out on a quixotic quest to return every lost glove to its owner.
03-02|corollary|KOR-uh-lair-ee|noun|Something that follows naturally from something else.|Quack believes in long lunches and, as a corollary, in short afternoons.
03-03|forestall|for-STAWL|verb|To prevent something by acting first.|To forestall any argument over the last dumpling, Quack ate it.
03-04|wry|RY|adjective|Dryly funny, with a twist of irony.|“That went beautifully,” said Quack, with a wry look at where the boat had been.
03-05|disparate|DISS-puh-rit|adjective|So different as to have little in common.|From such disparate elements as a boot, a lemon and some twine, Quack made a birthday present.
03-06|belie|bih-LY|verb|To give a false idea of something, or show it to be untrue.|Quack’s calm expression belied the fact that he was sitting on the evidence.
03-07|fraught|FRAWT|adjective|Full of danger, trouble or worry.|Given what he is filled with, Quack finds a chili contest fraught with danger.
03-08|skulduggery|skul-DUG-uh-ree|noun|Sly and underhanded dealings.|Quack suspected skulduggery at the bake sale when the judge left with the winner.
03-09|innocuous|ih-NOK-yoo-us|adjective|Harmless, or not likely to offend.|It began with an innocuous remark about cheese, and ended with Quack standing on a chair.
03-10|truculent|TRUK-yuh-lunt|adjective|Eager to argue or to pick a fight.|A truculent goose blocked the path, and Quack remembered an appointment elsewhere.
03-11|faux pas|foh PAH|noun|An embarrassing social blunder.|Quack’s faux pas was to toast the bride by the name of the caterer.
03-12|ambivalent|am-BIV-uh-lunt|adjective|Having mixed feelings, and pulled two ways at once.|Quack is ambivalent about swimming: he likes the lake, but not the wet.
03-13|obfuscate|OB-fuh-skayt|verb|To make something confusing, often on purpose.|Asked who broke the lamp, Quack obfuscated until somebody else had confessed.
03-14|judicious|joo-DISH-us|adjective|Showing good sense and sound judgment.|With the judicious use of cushions, Quack can see over the steering wheel.
03-15|bulwark|BULL-werk|noun|A strong defence against something.|Quack regards a good breakfast as a bulwark against the morning.
03-16|corroborate|kuh-ROB-uh-rayt|verb|To support a statement with further evidence.|Nobody could corroborate Quack’s alibi except the pudding, and there was none left.
03-17|onus|OH-nus|noun|The duty or responsibility to do something.|The onus is on Quack to prove that the hat was always that flat.
03-18|quotidian|kwoh-TID-ee-un|adjective|Ordinary, because it happens every day.|It is the quotidian things that delight Quack, such as the mail, the kettle and second lunch.
03-19|poignant|POYN-yunt|adjective|Touching, in a way that brings a pang of sadness.|Few sights are as poignant as Quack waving to a departing dessert trolley.
03-20|vestige|VESS-tij|noun|A last small trace of something that is gone.|Quack clung to the last vestige of his dignity, and to the awning.
03-21|sycophant|SIK-uh-funt|noun|Someone who flatters powerful people to gain by it.|Surrounded by sycophants, Quack came to believe that he could sing.
03-22|unflappable|un-FLAP-uh-bul|adjective|Staying calm, whatever happens.|Quack is unflappable, chiefly because of how his wings are sewn on.
03-23|abeyance|uh-BAY-uns|noun|A state of being put off or set aside for the time being.|Quack’s fitness plan is in abeyance until somebody finds the other shoe.
03-24|visceral|VISS-er-ul|adjective|Felt deep inside, rather than reasoned out.|Quack has a visceral dislike of scissors, and asks that they be kept in another room.
03-25|galvanize|GAL-vuh-nyz|verb|To shock or excite somebody into action.|The smell of toast galvanized Quack into action, or at least into one slipper.
03-26|penultimate|pih-NUL-tih-mut|adjective|Second to last, and not, as some think, the very last.|By the penultimate chapter Quack had accused everybody in the book but the butler.
03-27|eschew|ess-CHOO|verb|To avoid something on purpose, often on principle.|Quack eschews violence in all its forms, and most kinds of exercise.
03-28|opaque|oh-PAYK|adjective|Not letting light through, or hard to understand.|The instructions were opaque, so Quack held them up to the window.
03-29|bona fide|BOH-nuh fyd|adjective|Genuine, and made or done in good faith.|Quack is a bona fide expert on naps, with references from two sofas.
03-30|erstwhile|URST-wyl|adjective|Former, or belonging to an earlier time.|Across the courtroom, Quack nodded coolly to his erstwhile partner, the squirrel.
03-31|gambit|GAM-bit|noun|An opening move, risky but made to gain an advantage.|As an opening gambit Quack asked for the whole pizza, and so came away with half.
04-01|bamboozle|bam-BOO-zul|verb|To trick or confuse somebody thoroughly.|A pigeon bamboozled Quack into guarding an empty popcorn bag until noon.
04-02|extricate|EK-strih-kayt|verb|To free somebody from a tangle or a difficulty.|It took two firefighters and some butter to extricate Quack from the mailbox.
04-03|lackadaisical|lak-uh-DAY-zih-kul|adjective|Lacking energy or interest, in a dreamy way.|Quack swatted at the fly in such a lackadaisical manner that it settled down for a nap.
04-04|hubris|HYOO-briss|noun|The sort of pride that comes before a fall.|It was sheer hubris for Quack to wave to the crowd with both wings from a unicycle.
04-05|gusto|GUSS-toh|noun|Hearty enjoyment in doing something.|On the last high note, sung with great gusto, Quack was joined by two car alarms.
04-06|commensurate|kuh-MEN-ser-it|adjective|In fair proportion to something else.|Asking for a salary commensurate with his experience, Quack was given a bun.
04-07|meticulous|muh-TIK-yuh-lus|adjective|Taking great care over every detail.|Quack keeps meticulous records of every puddle he has met, with a star for depth.
04-08|devil’s advocate|DEV-ulz AD-vuh-kit|noun|Someone who argues the other side, to test an idea.|Playing devil’s advocate, Quack spoke up for the fox, and the hens asked him to leave.
04-09|salutary|SAL-yuh-tair-ee|adjective|Doing good, often by being unpleasant.|The cold shower had a salutary effect on Quack, who now looks before he opens a door.
04-10|harbinger|HAR-bin-jer|noun|A sign or messenger of something about to arrive.|The first robin is a harbinger of spring, and the first mud on Quack is another.
04-11|nadir|NAY-deer|noun|The very lowest point of something.|The evening reached its nadir when Quack was handed the bagpipes.
04-12|vindicate|VIN-dih-kayt|verb|To show that somebody was right, or not to blame, after all.|Quack, who had called the clams “ambitious,” was vindicated by nightfall.
04-13|antithesis|an-TITH-uh-sis|noun|The direct opposite of something.|Quack is the antithesis of a morning person, and by two o’clock of an afternoon one.
04-14|diffident|DIF-ih-dunt|adjective|Shy, from a lack of confidence in oneself.|In a diffident voice, Quack asked if anyone would mind his mentioning the fire.
04-15|obsequious|ub-SEE-kwee-us|adjective|Too eager to please and to obey.|The obsequious waiter bowed so low that Quack, for once, could see over somebody.
04-16|hyperbole|hy-PUR-buh-lee|noun|Exaggeration that is not meant to be taken literally.|Quack said, without hyperbole, that it was the finest sandwich in the history of the world.
04-17|nuance|NOO-ahnss|noun|A subtle shade of meaning or difference.|The nuances of wine are lost on Quack, who rates them all “wet.”
04-18|ruminate|ROO-mih-nayt|verb|To turn a thing over slowly in the mind, as a cow chews.|Quack was still ruminating on the menu when they began to stack the chairs.
04-19|puerile|PYOOR-yl|adjective|Childish, in a silly and tiresome way.|Quack finds knock-knock jokes puerile, and knows two hundred of them.
04-20|coalesce|koh-uh-LESS|verb|To come together into one.|Over the week the crumbs in Quack’s pocket coalesced into something very nearly a muffin.
04-21|eclectic|ih-KLEK-tik|adjective|Drawn from many different sources or styles.|Quack has eclectic taste in music: he likes opera, polkas and the dishwasher.
04-22|precarious|prih-KAIR-ee-us|adjective|Not at all secure, and likely to fall or fail.|From his precarious position on the top shelf, Quack asked whether anybody was free.
04-23|chutzpah|HOOT-spuh|noun|Shameless nerve, which one may or may not admire.|It took chutzpah to return half a pie and ask for all of the money, but Quack managed it.
04-24|mawkish|MAW-kish|adjective|Sentimental in a feeble, sickly way.|The card was so mawkish that Quack wept twice, and then bought six.
04-25|aphorism|AF-uh-riz-um|noun|A short, clever saying that holds a general truth.|Quack is fond of the aphorism “A bun in the hat is worth two in the shop.”
04-26|caveat|KAV-ee-aht|noun|A warning or condition attached to something.|Quack gave the recipe his full support, with the caveat that he had not read it.
04-27|dubious|DOO-bee-us|adjective|Doubtful, or not quite to be trusted.|Quack has the dubious honour of being the only duck banned from the duck pond.
04-28|ebullient|ih-BULL-yunt|adjective|Overflowing with cheerful energy.|The ebullient Quack hugged a hydrant, a mailbox and a man from Oshawa.
04-29|incongruous|in-KONG-groo-us|adjective|Out of place, and oddly unlike its surroundings.|Among the bodybuilders Quack made an incongruous figure, but he held the pose.
04-30|Hobson’s choice|HOB-sunz CHOYSS|noun|The choice of taking what is offered or nothing at all.|It was Hobson’s choice, turnip or nothing, and Quack asked for a moment to decide.
05-01|aplomb|uh-PLOM|noun|Calm confidence, especially when things go wrong.|Quack fell into the fountain with such aplomb that people threw coins.
05-02|soporific|sop-uh-RIF-ik|adjective|Tending to bring on sleep.|The lecture on carpets was so soporific that Quack woke up two lectures later.
05-03|foray|FOR-ay|noun|A brief venture into something new, or a quick raid.|Quack’s first foray into baking is now on display at the fire station.
05-04|ossify|OSS-ih-fy|verb|To harden, as bone does, and as habits and opinions may.|Quack’s bedtime routine has ossified into a ceremony, with a bell.
05-05|moot|MOOT|adjective|Open to debate, or no longer worth debating.|Whether to save Quack a slice became a moot point when he was found with the plate.
05-06|parsimonious|par-sih-MOH-nee-us|adjective|Stingy with money, or very sparing with anything.|The café is so parsimonious with its jam that Quack now brings a magnifying glass.
05-07|capitulate|kuh-PICH-uh-layt|verb|To give in, after holding out for a time.|After a three-hour standoff with the pickle jar, Quack capitulated and ordered in.
05-08|germane|jer-MAYN|adjective|Closely related to the matter in hand.|Quack’s remarks on ham were well received, but not germane to the budget.
05-09|sanctimonious|sangk-tih-MOH-nee-us|adjective|Making a show of being better than other people.|Having given up sugar until noon, Quack was sanctimonious about it from about nine.
05-10|impeccable|im-PEK-uh-bul|adjective|Without any fault or flaw.|Quack arrived with impeccable timing, just after the bill had been paid.
05-11|euphemism|YOO-fuh-miz-um|noun|A mild word used in place of a blunt one.|“Resting” is Quack’s usual euphemism for being stuck.
05-12|cogent|KOH-junt|adjective|Clear, logical and convincing.|Quack made a cogent argument for a second breakfast, with slides.
05-13|insipid|in-SIP-id|adjective|Lacking flavour, spirit or interest.|Quack sent back the soup as insipid, and was told that it was the finger bowl.
05-14|panacea|pan-uh-SEE-uh|noun|A remedy that is supposed to cure everything.|Quack believes that tea is a panacea, and has poured a little into the radio.
05-15|disinterested|diss-IN-truh-stid|adjective|Impartial, with nothing to gain. It does not properly mean bored.|As a disinterested party, Quack offered to hold the money.
05-16|red herring|red HAIR-ing|noun|A false clue that leads people off the trail.|The muddy boots were a red herring, planted by Quack, who had gone out in slippers.
05-17|purview|PUR-vyoo|noun|The range of what one is responsible for.|Weeding falls outside Quack’s purview, which covers the deck chair and the lemonade.
05-18|incisive|in-SY-siv|adjective|Clear, sharp and straight to the point.|Quack sat through the whole briefing, and then asked one incisive question, about lunch.
05-19|halcyon|HAL-see-un|adjective|Calm, golden and happy, as days in memory are.|Quack often speaks of the halcyon days of his youth, by which he means last Wednesday.
05-20|bane|BAYN|noun|A cause of constant trouble or misery.|Zippers are the bane of Quack’s existence, along with anything marked “easy open.”
05-21|riposte|rih-POHST|noun|A quick, clever reply, or a return thrust in fencing.|In May Quack thought of the perfect riposte to something a goose had said in March.
05-22|scintillating|SIN-tih-lay-ting|adjective|Brilliantly lively and clever.|Quack promised scintillating conversation, and then fell asleep on the bread basket.
05-23|empirical|em-PEER-ih-kul|adjective|Based on observation and experiment rather than on theory.|Quack has empirical evidence that toast lands butter side down, and needs more toast.
05-24|assiduous|uh-SIJ-oo-us|adjective|Careful, steady and hard-working.|By assiduous practice, Quack can now nap in any position, including upright at a desk.
05-25|supersede|soo-per-SEED|verb|To take the place of something older. It is spelled with an s, and not a c.|Quack’s new hat was meant to supersede the old one, which is underneath it.
05-26|bemused|bih-MYOOZD|adjective|Puzzled, or lost in thought. It does not mean amused.|Quack gave the parking meter a bemused look, and told it the time.
05-27|decorum|dih-KOR-um|noun|Proper and dignified behaviour.|Strict decorum was maintained throughout the banquet, even by Quack, inside the punch bowl.
05-28|apocryphal|uh-POK-rih-ful|adjective|Widely told, but probably not true.|The tale that Quack once swam to Greenland is apocryphal, and he tells it beautifully.
05-29|myopic|my-OP-ik|adjective|Short-sighted, whether in the eyes or in making plans.|It was myopic to eat the seeds, as Quack now sees from beside his empty garden.
05-30|exacerbate|ig-ZASS-er-bayt|verb|To make a bad situation worse.|Quack’s efforts with the mop only exacerbated the problem, which was now a lake.
05-31|dearth|DURTH|noun|A shortage, or too small a supply.|There is no dearth of advice on how to lift Quack out of a bucket.
06-01|conundrum|kuh-NUN-drum|noun|A puzzling problem with no easy answer.|How to be early without getting up is a conundrum that Quack has yet to solve.
06-02|reticent|RET-ih-sunt|adjective|Unwilling to speak freely. It does not mean merely reluctant.|Quack is reticent about his past, and changes the subject whenever the circus comes up.
06-03|interloper|IN-ter-loh-per|noun|Somebody who is where they do not belong.|The geese first treated Quack as an interloper, and later on as a cushion.
06-04|anachronism|uh-NAK-ruh-niz-um|noun|Something that belongs to another time than the one it appears in.|The only anachronism in Quack’s Roman play was the toaster, but it had most of the lines.
06-05|vacillate|VASS-ih-layt|verb|To keep changing one’s mind.|While Quack vacillated between the soup and the salad, the kitchen closed.
06-06|quid pro quo|kwid proh KWOH|noun|A favour given in return for another.|It was a simple quid pro quo: Quack kept quiet, and the cat kept the fish.
06-07|lucid|LOO-sid|adjective|Clear in thought, or easy to understand.|In a rare lucid moment, Quack saw that the map was a placemat.
06-08|facile|FASS-ul|adjective|Too easy or simple to be worth much.|“Just be taller” struck Quack as a facile solution.
06-09|reprieve|rih-PREEV|noun|The delay or cancelling of something unpleasant.|The washing machine broke down, and Quack was granted a last-minute reprieve.
06-10|impecunious|im-pih-KYOO-nee-us|adjective|Having little or no money.|Being impecunious until Friday, Quack paid the waiter in compliments.
06-11|paragon|PAIR-uh-gon|noun|A perfect model of some good quality.|Quack is a paragon of patience, and would like somebody to notice it more quickly.
06-12|sinecure|SY-nuh-kyoor|noun|A paid job that involves little or no work.|Quack holds a comfortable sinecure as night watchman at a mattress shop.
06-13|usurp|yoo-SURP|verb|To seize a place or power without any right to it.|The cat had usurped Quack’s chair, and there was talk of exile.
06-14|inscrutable|in-SKROO-tuh-bul|adjective|Impossible to read or interpret.|All through the poker game Quack wore an inscrutable smile, and he lost everything else.
06-15|disconsolate|diss-KON-suh-lit|adjective|Too unhappy to be comforted.|Quack was disconsolate over the broken biscuit, until he saw that there were now two.
06-16|pejorative|pih-JOR-uh-tiv|adjective|Expressing scorn or disapproval, as certain words do.|Quack was assured that “featherbrain” had not been meant in the pejorative sense.
06-17|catalyst|KAT-uh-list|noun|Something that sets off a change, or speeds it up.|One dropped sandwich was the catalyst for the whole affair with the gulls, as Quack tells it.
06-18|anathema|uh-NATH-uh-muh|noun|Something that a person cannot stand.|Early mornings are anathema to Quack, and so is anyone who whistles during them.
06-19|fastidious|fass-TID-ee-us|adjective|Very hard to please in matters of neatness or detail.|Quack is fastidious about his scarf, and has it pressed by sitting on it.
06-20|inchoate|in-KOH-it|adjective|Only just begun, and not yet properly formed.|Quack’s novel is still inchoate, and consists of a title and a ring from a teacup.
06-21|panache|puh-NASH|noun|Dash and flair, from an old word for a plume on a helmet.|With one borrowed feather and a great deal of panache, Quack joined the parade.
06-22|cognizant|KOG-nih-zunt|adjective|Aware of something, and mindful of it.|Quack signed to say that he was fully cognizant of the risks, and then asked what they were.
06-23|stoic|STOH-ik|adjective|Bearing pain or hardship without complaint.|Quack was stoic about the splinter, and told forty people how stoic he had been.
06-24|facetious|fuh-SEE-shus|adjective|Joking at the wrong moment, or about something serious.|Quack was not being facetious when he asked the judge for a cushion.
06-25|allay|uh-LAY|verb|To calm a fear, a doubt or a suspicion.|To allay any fears about his cooking, Quack ate the first pie himself, and then the rest.
06-26|posit|POZ-it|verb|To put something forward as a basis for argument.|Quack posits that if one nap is good, then nine must be better.
06-27|surreptitious|sur-up-TISH-us|adjective|Done slyly, so as not to be noticed.|After a surreptitious look at the last page, Quack acted surprised.
06-28|Catch-22|kach-twen-tee-TOO|noun|A trap in which each way out is blocked by the other.|It is a Catch-22: Quack cannot find his glasses until he has them on.
06-29|anecdotal|an-ik-DOH-tul|adjective|Based on stories rather than on careful study.|The evidence that pie cures colds is purely anecdotal, but Quack keeps adding to it.
06-30|ponderous|PON-der-us|adjective|Slow and heavy, in movement or in style.|By chapter two of his ponderous memoirs, read aloud, even Quack had left.
07-01|kudos|KOO-dohss|noun|Praise for something well done. The word is singular: there is no such thing as one kudo.|Full kudos went to Quack for the idea, and the money went to somebody else.
07-02|liminal|LIM-ih-nul|adjective|In between two states or places, as if on a threshold.|Quack does his best thinking in the liminal hour between breakfast and lunch.
07-03|debacle|dih-BAH-kul|noun|A sudden and complete failure.|After the debacle with the wedding cake, Quack was moved to balloons.
07-04|palpable|PAL-puh-bul|adjective|So strong that one can almost touch it.|There was palpable relief in the room when Quack put down the trombone.
07-05|contentious|kun-TEN-shus|adjective|Causing argument, or fond of it.|On the contentious issue of raisins, Quack has asked for police protection.
07-06|imbue|im-BYOO|verb|To fill with a feeling or a quality.|Ten years above a bakery had imbued Quack with patience, hope and cinnamon.
07-07|kitsch|KICH|noun|Art or decoration in cheerful, sentimental bad taste.|Quack knows that the singing lamp is kitsch, and would save it first in a fire.
07-08|mendacious|men-DAY-shus|adjective|Given to lying, or simply untrue.|Quack considers the bathroom scale mendacious, and no longer speaks to it.
07-09|gregarious|gruh-GAIR-ee-us|adjective|Fond of company, and happiest in a crowd.|Quack is so gregarious that he says goodbye to elevators.
07-10|credulous|KREJ-uh-lus|adjective|Too ready to believe what one is told.|Credulous to a fault, Quack has now bought the same bridge twice.
07-11|Occam’s razor|OK-umz RAY-zer|noun|The rule that the simplest explanation is usually the best place to start.|By Occam’s razor, the ghost that emptied the pantry was probably Quack.
07-12|kerfuffle|ker-FUF-ul|noun|A fuss or commotion over something small.|There was a kerfuffle at the crosswalk, and at the bottom of it was Quack, with a bun.
07-13|esoteric|ess-uh-TAIR-ik|adjective|Understood by only a small, specially informed group.|Quack’s library is strong on esoteric subjects, such as the history of lids.
07-14|irascible|ih-RASS-ih-bul|adjective|Quick to anger, and apt to sputter.|Quack is not irascible himself, but he has a famous cousin in a sailor suit.
07-15|aegis|EE-jiss|noun|Protection, backing or sponsorship.|Under the aegis of the Parks Department, or so his hat said, Quack closed the bench.
07-16|sanguine|SANG-gwin|adjective|Hopeful and confident that things will go well.|Quack is sanguine about the roof, as only a third of it is missing.
07-17|reverie|REV-uh-ree|noun|A pleasant state of being lost in daydreams.|A shout of “Fore!” roused Quack from his reverie, a little late.
07-18|acumen|AK-yuh-mun|noun|Sharp, quick judgment in practical matters.|As for business acumen, Quack sells one bun and eats the other eleven.
07-19|mellifluous|muh-LIF-loo-us|adjective|Smooth and sweet to hear, as though poured from a honey jar.|In his most mellifluous voice, Quack asked the vending machine to reconsider.
07-20|fathom|FATH-um|verb|To get to the bottom of something and understand it.|Quack cannot fathom how the light in the fridge knows that he is coming.
07-21|purport|per-PORT|verb|To claim to be something, often falsely.|The map purported to show buried treasure, and Quack dug up most of a golf course.
07-22|convoluted|kon-vuh-LOO-tid|adjective|Too twisting and complicated to follow easily.|Quack’s excuse was so convoluted that by the end of it he was owed an apology.
07-23|enervate|EN-er-vayt|verb|To drain of energy. It does not mean to energize.|Enervated by the heat and one flight of stairs, Quack took the rest of the tour lying down.
07-24|sporadic|spuh-RAD-ik|adjective|Happening now and then, with no pattern.|Quack’s attendance at the gym has been sporadic, in that he once went in by mistake.
07-25|relegate|REL-ih-gayt|verb|To move somebody down to a lower or less important place.|After his speech at the last wedding, Quack was relegated to the children’s table, and thrived.
07-26|Pyrrhic victory|PEER-ik VIK-tuh-ree|noun|A win that costs so much it is hardly a win at all.|Quack won the tug-of-war, but it was a Pyrrhic victory, as the rope had been his scarf.
07-27|undermine|un-der-MYN|verb|To weaken something gradually, often in secret.|Quack’s authority as a lifeguard was undermined by his water wings.
07-28|inveterate|in-VET-er-it|adjective|Settled in a habit, and unlikely to change.|An inveterate gambler, Quack will bet a raisin on any coin, and always on its edge.
07-29|quintessential|kwin-tuh-SEN-shul|adjective|Being the purest example of its kind.|Rain, a deck chair and a wet sandwich: to Quack it was the quintessential summer holiday.
07-30|candour|KAN-der|noun|Open and honest plainness in what one says.|In a moment of candour, Quack admitted that the hat was mostly for height.
07-31|expedient|ik-SPEE-dee-unt|adjective|Convenient for now, though perhaps not right or wise.|Face to face with the bear, Quack thought it expedient to agree.
08-01|minutiae|mih-NOO-shee-ee|noun|Small and often trifling details.|Quack leaves the minutiae of a voyage, such as the boat, to other people.
08-02|qualm|KWAHM|noun|An uneasy feeling of doubt about doing something.|Quack had no qualms about borrowing the ladder, but several once he was up it.
08-03|nascent|NAY-sunt|adjective|Just beginning to exist or to develop.|Quack’s nascent moustache turned out to be gravy.
08-04|prodigal|PROD-ih-gul|adjective|Recklessly wasteful. It does not mean returning after a long absence.|The prodigal Quack spent his entire inheritance on one very good cheese.
08-05|malinger|muh-LING-ger|verb|To pretend to be ill, so as to get out of work.|The doctor suspected Quack of malingering, since his cough had a tune.
08-06|discombobulated|diss-kum-BOB-yuh-lay-tid|adjective|Confused, flustered and quite put out.|With both feet in one flip-flop, Quack set off for the beach somewhat discombobulated.
08-07|jaunty|JAWN-tee|adjective|Lively, cheerful and pleased with oneself.|Quack wears his hat at a jaunty angle, having no way to keep it straight.
08-08|patina|puh-TEE-nuh|noun|A mellow look that comes with age and use.|It is not dirt, says Quack, but a patina, and it took him years.
08-09|nemesis|NEM-uh-sis|noun|A rival or enemy whom one never manages to beat.|Across the lawn, Quack caught sight of his old nemesis, the sprinkler.
08-10|succinct|suk-SINGKT|adjective|Clearly expressed in few words.|Asked to be succinct, Quack cut his one-hour toast to fifty minutes.
08-11|dichotomy|dy-KOT-uh-mee|noun|A division into two sharply opposed parts.|Quack has always rejected the false dichotomy between cake and pie.
08-12|raison d’être|ray-zohn DET-ruh|noun|The reason that somebody or something exists.|For Quack, sitting on things is not just a hobby but a raison d’être.
08-13|acerbic|uh-SUR-bik|adjective|Sharp and biting, above all in wit or criticism.|The heron’s acerbic review of Quack’s soup was one word long, and the word was “why.”
08-14|fulsome|FULL-sum|adjective|Excessive and insincere, as of praise. Many now use it to mean generous.|The fox was fulsome in its praise of the henhouse, and Quack counted the hens.
08-15|vicarious|vy-KAIR-ee-us|adjective|Felt through somebody else’s experience.|Quack gets a vicarious thrill from watching other people jog.
08-16|dilettante|DIL-ih-tahnt|noun|Someone who dabbles in an art or subject without real commitment.|Quack is a dilettante at the violin, the tuba and, for one afternoon, the law.
08-17|officious|uh-FISH-us|adjective|Bossy, and too ready to give orders or unwanted help.|Given a whistle, Quack grew officious, and by noon nobody was allowed to swim, sit or leave.
08-18|foreboding|for-BOH-ding|noun|A feeling that something bad is on its way.|A sense of foreboding came over Quack when he heard the bath running.
08-19|specious|SPEE-shus|adjective|Sounding right, but actually wrong.|“If I nap now, I save time later” is a specious argument, and Quack has built a life on it.
08-20|arduous|AR-joo-us|adjective|Hard and tiring, and needing great effort.|After the arduous climb out of the armchair, Quack lay down.
08-21|insular|IN-suh-ler|adjective|Narrow in outlook, from being cut off from others.|The upper pond is rather insular, and after nine years there Quack is still “the new fellow.”
08-22|litmus test|LIT-mus test|noun|A single test that settles the matter.|Quack’s litmus test for a friend is whether they offer you the window seat.
08-23|curtail|ker-TAYL|verb|To cut something short, or reduce it.|Quack has agreed to curtail his spending, starting with the vegetables.
08-24|oblivious|uh-BLIV-ee-us|adjective|Not noticing what is going on around one.|Quack read on, oblivious to the fact that the tide had gone out, and his deck chair with it.
08-25|altruism|AL-troo-iz-um|noun|Unselfish concern for the good of others.|In an act of pure altruism, Quack let everybody else have the salad.
08-26|wistful|WIST-ful|adjective|Full of quiet, slightly sad longing.|Quack gave the last ice cream truck of the summer a long and wistful look.
08-27|mercurial|mer-KYOOR-ee-ul|adjective|Changing mood quickly and without warning.|The mercurial chef hugged Quack, dismissed him and hugged him again, all before the eggs were done.
08-28|glib|GLIB|adjective|Smooth and easy in speech, but shallow or insincere.|Quack had a glib answer for everything until they asked him where the boat was.
08-29|watershed|WAW-ter-shed|noun|A turning point, after which things are never the same.|The invention of sliced bread was a watershed moment, and Quack keeps its birthday.
08-30|beholden|bih-HOHL-dun|adjective|Owing somebody a favour, or under an obligation.|Quack does not like to be beholden to anybody, and so pays for his toast in song.
08-31|anodyne|AN-uh-dyn|adjective|Bland and harmless, so as to offend nobody.|Quack’s speech was so anodyne that both sides clapped, and neither could say for what.
09-01|plethora|PLETH-er-uh|noun|Far more of something than anyone needs.|By morning a plethora of zucchini had been left on Quack’s doorstep, and no note.
09-02|egregious|ih-GREE-jus|adjective|Remarkably bad, and impossible to overlook.|In an egregious breach of etiquette, Quack blew out somebody else’s candles.
09-03|desultory|DESS-ul-tor-ee|adjective|Going from one thing to another with no plan or real interest.|Quack made a desultory attempt at tidying, which is to say that he moved a sock.
09-04|quell|KWEL|verb|To put an end to something, or to calm it.|Quack quelled the uprising in the playpen with a single stern biscuit.
09-05|inured|ih-NYOORD|adjective|Used to something unpleasant, and so no longer troubled by it.|Quack has grown so inured to criticism that he hums along with it.
09-06|sacrosanct|SAK-roh-sangkt|adjective|Too important to be changed or interfered with.|In Quack’s calendar the three o’clock nap is sacrosanct, and so is the two o’clock.
09-07|epiphany|ih-PIF-uh-nee|noun|A sudden flash of understanding.|Halfway across the road Quack had an epiphany, and he had lost it by the curb.
09-08|amorphous|uh-MOR-fus|adjective|Without a clear shape or form.|“It is amorphous on purpose,” said Quack of his sculpture, his business plan and himself.
09-09|conciliatory|kun-SIL-ee-uh-tor-ee|adjective|Meant to make peace or win somebody over.|In a conciliatory gesture, Quack offered the goose half of its own sandwich.
09-10|redolent|RED-uh-lunt|adjective|Smelling strongly of something, or calling it to mind.|Quack came back from the campfire redolent of woodsmoke, and somewhat shorter in the scarf.
09-11|impugn|im-PYOON|verb|To call somebody’s honesty or motives into question.|Quack will not have his motives impugned, least of all accurately.
09-12|de facto|day FAK-toh|adjective|So in practice, whether or not it is official.|Nobody had elected Quack, but as the one holding the keys he was the de facto chair.
09-13|fortuitous|for-TOO-ih-tus|adjective|Happening by chance. It does not, strictly, mean lucky.|Their meeting was fortuitous: Quack fell off the awning just as the baker looked up.
09-14|temerity|tuh-MAIR-ih-tee|noun|Reckless boldness, or outright nerve.|A pigeon had the temerity to ask Quack whether that was his real nose.
09-15|denouement|day-noo-MAHN|noun|The last part of a story, where the knots are untied.|In the denouement the detective named the thief, and Quack put back the spoons.
09-16|prosaic|proh-ZAY-ik|adjective|Ordinary, and lacking in imagination.|They had hoped for a ghost, but the truth was more prosaic: Quack was in the piano.
09-17|criterion|kry-TEER-ee-un|noun|A standard to judge by. One criterion, two or more criteria.|Quack’s sole criterion for a good restaurant is that it be open.
09-18|tenuous|TEN-yoo-us|adjective|Very thin, weak or slight.|Quack’s claim to the throne is tenuous, and rests on having once sat in it.
09-19|solicitous|suh-LISS-ih-tus|adjective|Showing kind concern for somebody’s comfort.|A solicitous nurse asked Quack how he was feeling, and he said, “Squashy.”
09-20|chagrin|shuh-GRIN|noun|Annoyance or embarrassment at having failed or been wrong.|Much to his chagrin, Quack discovered that he had been waving to a coat rack.
09-21|tour de force|toor duh FORSS|noun|A brilliant feat of skill or strength.|Quack’s Hamlet was a tour de force, and some four hours longer than expected.
09-22|ameliorate|uh-MEEL-yuh-rayt|verb|To make a bad situation better.|Quack tried to ameliorate the situation by opening a window, and the papers went out of it.
09-23|indelible|in-DEL-ih-bul|adjective|Impossible to wash off or to forget.|Quack’s visit left an indelible impression on the hostess, and on the sofa.
09-24|perspicacious|pur-spih-KAY-shus|adjective|Quick to notice and understand what others miss.|The perspicacious Quack was first to remark that the boat had been lower for some time.
09-25|garrulous|GAIR-uh-lus|adjective|Talking a great deal, mostly about nothing much.|Quack sat down beside a garrulous parrot, and neither of them has finished yet.
09-26|boondoggle|BOON-dog-ul|noun|A wasteful, pointless project kept going at somebody else’s expense.|The heated birdbath was a costly boondoggle, though Quack’s report calls it “a warm success.”
09-27|nonplussed|non-PLUST|adjective|Too surprised to know what to do. It does not mean unimpressed.|Handed a baby by a stranger in a hurry, Quack was nonplussed, and so was the baby.
09-28|foible|FOY-bul|noun|A small, forgivable weakness of character.|Quack’s friends put up with his foibles, of which they keep a numbered list.
09-29|precedent|PRESS-ih-dunt|noun|An earlier case that serves as an example or rule for later ones.|Bringing Quack pancakes in bed, just once, set a dangerous precedent.
09-30|humility|hyoo-MIL-ih-tee|noun|The quality of not thinking oneself above others, or always right.|With humility, Quack asked what he had got wrong, and then he listened.
10-01|inexorable|in-EK-ser-uh-bul|adjective|Impossible to stop or to turn aside.|With the inexorable progress of a glacier, Quack made his way along the buffet.
10-02|oxymoron|ok-sih-MOR-on|noun|A phrase that joins two words of opposite meaning.|Quack considers “light lunch” an oxymoron, and a cruel one.
10-03|harrowing|HAIR-oh-ing|adjective|Deeply distressing or frightening.|Quack gave a harrowing account of his journey through the spin cycle.
10-04|deleterious|del-ih-TEER-ee-us|adjective|Harmful, often in a slow or hidden way.|Work has a deleterious effect on Quack’s napping, and he has raised the matter.
10-05|renege|rih-NEG|verb|To go back on a promise or an agreement.|Quack has never reneged on a promise, but he does make them very quietly.
10-06|quorum|KWOR-um|noun|The fewest members who must be present for a vote to count.|Lacking a quorum, Quack propped up two coats and a mop, and the motion passed.
10-07|circumspect|SUR-kum-spekt|adjective|Careful to weigh the risks before acting or speaking.|Quack is circumspect in his dealings with geese, and gets everything in writing.
10-08|ostensible|uh-STEN-suh-bul|adjective|Said to be the real reason, but perhaps not so.|The ostensible purpose of Quack’s visit was to return a book, but he had brought a fork.
10-09|paramount|PAIR-uh-mownt|adjective|More important than anything else.|“Safety is paramount,” said Quack, and he strapped the helmet on the cake.
10-10|serendipity|sair-un-DIP-ih-tee|noun|The happy luck of finding good things you were not looking for.|By pure serendipity, Quack sat down to rest on somebody’s forgotten sandwich.
10-11|zeitgeist|ZYT-gyst|noun|The spirit or mood of a particular time.|Quack claims to have captured the zeitgeist, and keeps it in a jar by the door.
10-12|malaise|muh-LAYZ|noun|A vague feeling that all is not well.|A general malaise had settled on the office, and Quack traced it to the empty biscuit tin.
10-13|benign|bih-NYN|adjective|Gentle, kindly or harmless.|Under Quack’s policy of benign neglect, the garden has become mostly squirrels.
10-14|ubiquitous|yoo-BIK-wih-tus|adjective|Seeming to be everywhere at once.|By October pumpkin spice is ubiquitous, and Quack has found some in his hat.
10-15|nonchalant|non-shuh-LAHNT|adjective|Casually calm, as if nothing much mattered.|Quack did his best to look nonchalant, but the lobster would not let go.
10-16|crescendo|kruh-SHEN-doh|noun|A gradual build-up in sound or force, and not, strictly, the peak it reaches.|Quack’s snoring rose in a slow crescendo, until the orchestra gave up and followed him.
10-17|implacable|im-PLAK-uh-bul|adjective|Impossible to calm, satisfy or win over.|The swan was an implacable enemy, and sent Quack a card every year to say so.
10-18|umbrage|UM-brij|noun|Offence taken at a slight, real or imagined.|Quack took umbrage when a child dressed as a duck was called more convincing.
10-19|burgeon|BUR-jun|verb|To grow or spread quickly.|Quack’s collection of single gloves has burgeoned, and now has a room of its own.
10-20|disabuse|diss-uh-BYOOZ|verb|To free somebody from a mistaken belief.|Nobody had the heart to disabuse Quack of the notion that the applause was for him.
10-21|compunction|kum-PUNGK-shun|noun|A pang of guilt, or a scruple.|Without the slightest compunction, or the slightest pause, Quack took the last samosa.
10-22|uncanny|un-KAN-ee|adjective|Strange, in a way that is hard to explain.|Quack has an uncanny ability to appear just as the oven is opened.
10-23|macabre|muh-KAH-bruh|adjective|Grim and ghostly, in a way that prickles the neck.|Quack has a taste for the macabre, and waves every night to the skeleton next door.
10-24|peripatetic|pair-uh-puh-TET-ik|adjective|Travelling from place to place, above all for one’s work.|Quack leads a peripatetic life, chiefly because he falls asleep on buses.
10-25|carte blanche|kart BLAHNSH|noun|Complete freedom to do as one thinks best.|Given carte blanche to redecorate, Quack painted everything the colour of toast.
10-26|gobsmacked|GOB-smakt|adjective|So astonished that no words will come.|Quack was gobsmacked to learn that the moon is not part of Mississauga.
10-27|ominous|OM-ih-nus|adjective|Suggesting that something bad is about to happen.|There was an ominous silence from the kitchen, and then Quack said, “Nobody come in.”
10-28|fractious|FRAK-shus|adjective|Bad-tempered and hard to control.|Quack united the fractious committee at last, by singing.
10-29|preclude|prih-KLOOD|verb|To rule something out beforehand, or make it impossible.|In Quack’s view a full stomach does not preclude dessert, but merely delays it.
10-30|tacit|TASS-it|adjective|Understood without being said.|By tacit agreement, nobody mentioned that Quack’s new hat was a flowerpot.
10-31|spectre|SPEK-ter|noun|A ghost, or a worry that haunts you like one.|One glance at the laundry basket raised, for Quack, the spectre of another bath.
11-01|extraneous|ik-STRAY-nee-us|adjective|Not needed, or having nothing to do with the matter.|Told to cut anything extraneous from his report, Quack handed in the staple.
11-02|construe|kun-STROO|verb|To understand or explain something in a particular way.|The “Keep Out” sign was construed by Quack as more of an opening offer.
11-03|vaunted|VAWN-tid|adjective|Much boasted about, and often too much.|Quack’s vaunted sense of balance did not survive the second stepping stone.
11-04|subterfuge|SUB-ter-fyooj|noun|A trick used to hide something or to get out of it.|By a clever subterfuge involving two hats, Quack got into the buffet twice.
11-05|dogged|DOG-id|adjective|Stubbornly persistent, in a way that one admires.|By dogged determination Quack reached the top of the stairs, and forgot what for.
11-06|je ne sais quoi|zhuh nuh say KWAH|noun|An appealing quality that cannot quite be named.|The stew had a certain je ne sais quoi, which turned out to be Quack’s mitten.
11-07|elicit|ih-LISS-it|verb|To draw out a response. Not to be confused with illicit.|After an hour of jokes Quack had elicited a single cough, which he wrote down as a laugh.
11-08|tantamount|TAN-tuh-mownt|adjective|As good as something else, or equal to it in effect.|To Quack, a closed bakery is tantamount to a declaration of war.
11-09|salient|SAY-lee-unt|adjective|Most noticeable or most important.|Quack summed up the salient points of the meeting: it was long, and there were no sandwiches.
11-10|modicum|MOD-ih-kum|noun|A small amount, above all of something worth having.|With a modicum of planning, said Quack from the tree, somebody would have brought a ladder.
11-11|remembrance|rih-MEM-bruns|noun|The keeping of someone or something in the mind and heart.|At eleven o’clock Quack took off his hat in remembrance, and stood very still.
11-12|vicissitudes|vih-SISS-ih-toodz|noun|The ups and downs of life or fortune.|Through all the vicissitudes of life, Quack has kept the same hat and most of his beans.
11-13|petulant|PECH-uh-lunt|adjective|Sulky and bad-tempered, like a child refused a treat.|With a petulant sniff, Quack took his ball home, and everybody else’s ball too.
11-14|kismet|KIZ-met|noun|Fate, above all when it seems to have been kind.|The only empty seat was beside the dessert cart, and Quack called it kismet.
11-15|myriad|MEER-ee-ud|adjective|Countless, or too many to number.|Of the myriad ways to fold a map, Quack has found four, and none of them closes it.
11-16|gauche|GOHSH|adjective|Socially awkward, and lacking in grace.|Quack thought it gauche to mention the flood before the soup had been cleared.
11-17|shenanigans|shuh-NAN-ih-gunz|noun|Playful mischief, or slightly shady goings-on.|After last night’s shenanigans at the museum, one dinosaur was wearing Quack’s scarf.
11-18|juxtapose|JUK-stuh-pohz|verb|To put things side by side, so as to show the contrast.|The portrait juxtaposes Quack and a racehorse, to the advantage of neither.
11-19|prescient|PRESH-unt|adjective|Seeming to know what will happen before it does.|It was prescient of Quack to bring an umbrella to the custard pie contest.
11-20|astute|uh-STOOT|adjective|Quick to see how things really stand, and to use it.|Quack made the astute observation that whoever holds the knife gets the corner piece.
11-21|quibble|KWIB-ul|verb|To argue or complain about trifles.|Quack will not quibble over the price, but he will stand there sighing until it drops.
11-22|sangfroid|sahn-FRWAH|noun|Coolness in the face of danger, from the French for cold blood.|With admirable sangfroid, Quack finished his tea as the tent came down.
11-23|verisimilitude|vair-ih-sih-MIL-ih-tood|noun|The appearance of being true or real.|For verisimilitude Quack gave his pirate a limp, and then forgot which leg it was in.
11-24|relinquish|rih-LING-kwish|verb|To let go of something, or give it up, often unwillingly.|After a long struggle Quack relinquished the remote control, but not the batteries.
11-25|contrite|kun-TRYT|adjective|Truly sorry for having done wrong.|Quack looked so contrite about the vase that he was given a biscuit, and began to eye the lamp.
11-26|incognito|in-kog-NEE-toh|adverb|In disguise, so as not to be recognized.|Quack went to the party incognito, as a larger duck.
11-27|forte|FOR-tay|noun|The thing that a person does best.|Punctuality is not Quack’s forte, as he explained to the back of the train.
11-28|gratuitous|gruh-TOO-ih-tus|adjective|Uncalled for, and done without good reason.|Quack enjoyed the film, apart from a gratuitous scene with orange sauce.
11-29|penchant|PEN-chunt|noun|A strong liking, or a habit of preferring something.|Quack has a penchant for dramatic exits, and so is often back for his hat.
11-30|recalcitrant|rih-KAL-sih-trunt|adjective|Stubbornly refusing to do as one is told.|Quack reasoned with the recalcitrant zipper, then pleaded, then wore the coat as a cape.
12-01|maverick|MAV-er-ik|noun|Someone who thinks independently and will not follow the herd.|Ever the maverick, Quack flew north for the winter, by bus.
12-02|impromptu|im-PROMP-too|adjective|Done without any planning or rehearsal.|Quack gave an impromptu speech, drawing on eleven pages of notes.
12-03|pragmatic|prag-MAT-ik|adjective|Concerned with what works rather than with ideals.|Taking a pragmatic view of the hole in the boat, Quack sat on it.
12-04|misnomer|miss-NOH-mer|noun|A name that does not fit the thing it is given to.|“Fun run” is a misnomer twice over, as Quack told the people carrying him.
12-05|duplicity|doo-PLISS-ih-tee|noun|Double-dealing, or saying one thing and doing another.|The squirrel’s duplicity shocked Quack, who had been planning to cheat it first.
12-06|solace|SOL-iss|noun|Comfort in a time of sadness.|There is solace in something soft to hold, and that is Quack’s whole profession.
12-07|avuncular|uh-VUNG-kyuh-ler|adjective|Kind and jolly, like a good uncle.|Quack gave the snowman an avuncular pat on the shoulder, and its arm came off.
12-08|quandary|KWON-duh-ree|noun|A state of doubt over what to do.|Two parties on one night left Quack in a quandary, and then in a taxi between them.
12-09|schadenfreude|SHAH-dun-froy-duh|noun|Pleasure taken in somebody else’s misfortune.|Quack felt a twinge of schadenfreude when the swan slipped, and then he slipped too.
12-10|dovetail|DUV-tayl|verb|To fit together neatly, as plans or wooden joints may.|Their plans dovetailed perfectly: the baker was leaving early, and Quack had found a key.
12-11|ad hoc|ad HOK|adjective|Set up for one particular purpose, as the need arises.|An ad hoc committee was formed to find the missing biscuits, and Quack chaired it with his mouth full.
12-12|pedantic|pih-DAN-tik|adjective|Too concerned with small rules and correct details.|Not wishing to be pedantic, Quack said only that the building was on fire, and not “in flames.”
12-13|stymie|STY-mee|verb|To block somebody, or get in the way of a plan.|Quack’s daring escape was stymied by a doorknob.
12-14|alacrity|uh-LAK-rih-tee|noun|Cheerful, eager readiness.|Quack accepted the dinner invitation with alacrity, and some days before it was sent.
12-15|blasé|blah-ZAY|adjective|Unimpressed, because one has seen it all before.|After one weekend in Buffalo, Quack is quite blasé about foreign travel.
12-16|refute|rih-FYOOT|verb|To prove something wrong. Merely denying it is not refuting it.|Quack refuted the claim that nobody could eat forty dumplings, and then lay down.
12-17|ersatz|AIR-zahts|adjective|Made as a substitute, and not as good as the real thing.|The café served an ersatz cream, which Quack, to be polite, described as “white.”
12-18|foist|FOYST|verb|To force something unwanted on somebody.|Quack foisted the fruitcake on a neighbour, and by Friday it was back, with a bow on.
12-19|pristine|prih-STEEN|adjective|Clean, fresh and as good as new.|The snow in the park was pristine, and Quack admired it for nearly a minute before he jumped.
12-20|ramification|ram-ih-fih-KAY-shun|noun|A consequence, often one that nobody foresaw.|Quack had not considered the ramifications of teaching the parrot his password.
12-21|modus operandi|MOH-dus op-uh-RAN-dee|noun|A person’s usual way of doing something.|Crumbs on the sill and a hat in the hedge: it was Quack’s modus operandi exactly.
12-22|zero-sum|zeer-oh-SUM|adjective|Of a contest, such that one side gains only what the other loses.|Quack regards dessert as a zero-sum game, and keeps his elbows out.
12-23|resilient|rih-ZIL-yunt|adjective|Able to recover quickly from trouble.|Quack is remarkably resilient, and also bounces.
12-24|perfunctory|per-FUNGK-tuh-ree|adjective|Done as a routine, with little care or interest.|With a perfunctory nod to the vegetables, Quack moved along to the pudding.
12-25|largesse|lar-ZHESS|noun|Generous giving, or the gifts themselves.|In a fit of largesse, Quack gave every pigeon half a peanut and a signed photograph.
12-26|inadvertent|in-ud-VUR-tunt|adjective|Done by accident, and not on purpose.|With an inadvertent sneeze at the auction, Quack became the owner of a piano.
12-27|remiss|rih-MISS|adjective|Careless or forgetful about a duty.|It would be remiss of Quack not to thank the chair.
12-28|clandestine|klan-DESS-tin|adjective|Kept secret, because it would not be allowed.|At a clandestine meeting behind the greenhouse, Quack received the marmalade.
12-29|gainsay|gayn-SAY|verb|To deny something, or speak against it.|Nobody could gainsay Quack’s claim to be the finest duck in the room.
12-30|elucidate|ih-LOO-sih-dayt|verb|To make something clear by explaining it.|Quack tried to elucidate the rules by saying them again, more loudly.
12-31|auld lang syne|awld lang SYNE|phrase|Times long past, remembered with affection.|Quack waved to the last streetcar of the year for auld lang syne, and it rang its bell.
"""
