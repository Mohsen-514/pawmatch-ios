// Care and safety guides for owners in Egypt (1.5.1).
// General advice written by the PawMatch team from public veterinary sources; not a diagnosis.
// Status: waiting for review by a partner vet before Early Access (shown in the app).

export type Guide = {
  id: string; icon: string; minutes: number; forWho: 'Dogs' | 'Cats' | 'Dogs and cats';
  en: { title: string; intro: string; sections: [string, string[]][] };
  ar: { title: string; intro: string; sections: [string, string[]][] };
};

export const GUIDES: Guide[] = [
  {
    id: 'emergency', icon: 'medkit-outline', minutes: 3, forWho: 'Dogs and cats',
    en: { title: 'When to go to a 24-hour vet now', intro: 'Some signs cannot wait until morning. If you see one, call a 24-hour clinic on the way.',
      sections: [
        ['Go now if your pet', ['Struggles to breathe, or the gums are blue, grey or very pale.', 'Collapses, has a seizure, or cannot stand.',
          'Has a swollen, hard belly and tries to vomit but nothing comes out (dogs: can be bloat).', 'Ate poison, rat bait, medicine for people, chocolate or grapes.',
          'Has bad bleeding, was hit by a car, or fell from a balcony.', 'Male cat strains in the litter box and passes no urine.', 'Is very hot, panting hard and weak after heat or a walk.']],
        ['On the way', ['Call the clinic so they are ready.', 'Bring the packet of anything your pet ate.', 'Keep your pet warm and still; carry cats in a closed carrier.',
          'Do not give human medicine (paracetamol and ibuprofen are dangerous for pets).']],
      ] },
    ar: { title: 'إمتى تروح لدكتور بيطري ٢٤ ساعة حالًا', intro: 'فيه علامات ماينفعش تستنى للصبح. لو شفت واحدة منهم، كلم عيادة ٢٤ ساعة وانت في الطريق.',
      sections: [
        ['روح حالًا لو أليفك', ['بيتنفس بصعوبة، أو اللثة لونها أزرق أو رمادي أو باهتة جدًا.', 'وقع، أو جاتله تشنجات، أو مش قادر يقف.',
          'بطنه منفوخة وناشفة وبيحاول يرجّع ومفيش حاجة بتطلع (في الكلاب ممكن تكون التواء معدة).', 'أكل سم، أو طعم فيران، أو دوا بني آدمين، أو شوكولاتة، أو عنب.',
          'بينزف جامد، أو عربية خبطته، أو وقع من بلكونة.', 'قط ذكر بيزق في الليتر بوكس ومفيش بول بينزل.', 'سخن جدًا وبينهج جامد وضعيف بعد الحر أو المشي.']],
        ['وانت في الطريق', ['كلم العيادة عشان يكونوا جاهزين.', 'خد معاك علبة أي حاجة أكلها.', 'خليه دافي وهادي؛ والقطط في شنطة مقفولة.',
          'ماتديهوش أدوية بني آدمين (الباراسيتامول والإيبوبروفين خطر على الحيوانات).']],
      ] },
  },
  {
    id: 'heat', icon: 'sunny-outline', minutes: 3, forWho: 'Dogs and cats',
    en: { title: 'Summer heat and heatstroke', intro: 'Cairo summers are hard on pets, especially flat-faced breeds (Pug, Bulldog, Persian), old, overweight and very furry pets.',
      sections: [
        ['Prevent it', ['Walk before 8 am or after sunset. Test the pavement with your hand: if it is too hot for 5 seconds, it is too hot for paws.',
          'Always leave water and shade. Never leave a pet in a parked car, even for a few minutes.', 'Keep play short and calm in the afternoon.']],
        ['Signs of heatstroke', ['Very heavy panting, thick drool, bright red tongue.', 'Weakness, wobbling, vomiting or diarrhoea.', 'Cats panting with the mouth open.']],
        ['What to do', ['Move to shade or air-conditioning.', 'Wet the body with cool (not ice) water and use a fan.', 'Offer small sips of water.', 'Go to a vet even if your pet seems better: heatstroke can harm organs later.']],
      ] },
    ar: { title: 'حر الصيف وضربة الشمس', intro: 'صيف القاهرة صعب على الحيوانات، خصوصًا الوشوش المفلطحة (بج، بولدوج، شيرازي)، والكبار في السن، والتخان، واللي فروتهم كتيرة.',
      sections: [
        ['اتجنبها', ['امشي قبل ٨ الصبح أو بعد المغرب. جرب الأرض بإيدك: لو سخنة عليك ٥ ثواني، يبقى سخنة على رجليه.',
          'سيب مية وضل دايمًا. ماتسيبش أليفك في عربية راكنة ولا دقايق.', 'خلي اللعب بعد الضهر قصير وهادي.']],
        ['علامات ضربة الشمس', ['نهجان جامد جدًا، وريالة تقيلة، ولسان أحمر قوي.', 'ضعف، أو ترنح، أو ترجيع، أو إسهال.', 'قطة بتنهج وبقها مفتوح.']],
        ['تعمل إيه', ['نقله لضل أو تكييف.', 'بل جسمه بمية فاترة (مش تلج) وشغل مروحة.', 'اديله مية بشويش.', 'روح للدكتور حتى لو بقى أحسن: ضربة الشمس ممكن تأذي الأعضاء بعدين.']],
      ] },
  },
  {
    id: 'ticks', icon: 'bug-outline', minutes: 3, forWho: 'Dogs and cats',
    en: { title: 'Ticks, fleas and tick fever', intro: 'Ticks and fleas are active most of the year in Egypt. Ticks can pass on blood diseases (often called "tick fever").',
      sections: [
        ['Protect every month', ['Use a tick and flea treatment your vet recommends (spot-on, tablet or collar) and keep to the dates.',
          'Never use a dog product on a cat: some dog treatments are poisonous to cats.', 'Wash bedding often and treat every pet in the home.']],
        ['After walks', ['Check ears, between toes, under the collar and armpits.', 'Remove a tick with a tick tool or fine tweezers close to the skin, pulling slowly. Do not burn it or use oil.']],
        ['See a vet if', ['Your pet is tired, stops eating, has a fever, pale gums, or red or dark urine after ticks were seen.']],
      ] },
    ar: { title: 'القراد والبراغيت وحمى القراد', intro: 'القراد والبراغيت موجودين أغلب السنة في مصر. القراد ممكن ينقل أمراض دم (اللي الناس بتسميها "حمى القراد").',
      sections: [
        ['احميه كل شهر', ['استخدم علاج قراد وبراغيت الدكتور يقولك عليه (نقط، أو حباية، أو طوق) والتزم بالمواعيد.',
          'ماتحطش أبدًا منتج كلاب على قطة: فيه علاجات كلاب سامة للقطط.', 'اغسل فرشته كتير وعالج كل الحيوانات اللي في البيت.']],
        ['بعد المشي', ['بص في الودان، وبين الصوابع، وتحت الطوق، وتحت الإيدين.', 'شيل القرادة بأداة القراد أو بملقاط رفيع قريب من الجلد واسحب بالراحة. ماتحرقهاش ولا تحط زيت.']],
        ['روح للدكتور لو', ['أليفك تعبان، أو بطّل ياكل، أو عنده حرارة، أو لثته باهتة، أو البول أحمر أو غامق بعد ما شفت قراد.']],
      ] },
  },
  {
    id: 'vaccines', icon: 'shield-checkmark-outline', minutes: 4, forWho: 'Dogs and cats',
    en: { title: 'Vaccines, deworming and the dog licence', intro: 'Your vet sets the exact plan for your pet. This is what most owners in Egypt should expect.',
      sections: [
        ['Puppies and kittens', ['A course of core vaccines starts at about 6–8 weeks, with boosters every 3–4 weeks until about 16 weeks.',
          'Dogs: distemper, parvovirus, hepatitis, and usually leptospirosis. Cats: panleukopenia, herpes and calicivirus.', 'Rabies vaccine from about 12 weeks, then as your vet says (often yearly).']],
        ['Every year', ['A check-up with boosters.', 'Deworming every 3 months for adults (more often for puppies and kittens).', 'Keep the vaccine card: you need it for travel, boarding and grooming.']],
        ['Dog licence in Egypt', ['A 2023 law (Law 29 of 2023) requires dogs to be licensed; it is linked to rabies vaccination.',
          'Fees depend on the breed, and some breeds count as dangerous with stricter rules.', 'Ask your vet hospital or the veterinary directorate of your governorate how to apply.']],
      ] },
    ar: { title: 'التطعيمات والديدان وترخيص الكلاب', intro: 'الدكتور هو اللي بيحدد الخطة بالظبط لأليفك. ده اللي أغلب الأصحاب في مصر يتوقعوه.',
      sections: [
        ['الجراوي والقطط الصغيرة', ['التطعيمات الأساسية بتبدأ من حوالي ٦–٨ أسابيع، وجرعات منشطة كل ٣–٤ أسابيع لحد حوالي ١٦ أسبوع.',
          'الكلاب: السعر (الديستمبر)، والبارفو، والتهاب الكبد، وغالبًا اللبتوسبيرا. القطط: البانليكوبينيا، والهربس، والكاليسي.', 'تطعيم السعار من حوالي ١٢ أسبوع، وبعد كده زي ما الدكتور يقول (غالبًا كل سنة).']],
        ['كل سنة', ['كشف مع الجرعات المنشطة.', 'دوا ديدان كل ٣ شهور للكبار (وأكتر للصغيرين).', 'احتفظ بكارت التطعيم: هتحتاجه في السفر والفندقة والجرومينج.']],
        ['ترخيص الكلاب في مصر', ['قانون سنة ٢٠٢٣ (القانون رقم ٢٩ لسنة ٢٠٢٣) بيلزم بترخيص الكلاب، والترخيص مربوط بتطعيم السعار.',
          'الرسوم بتختلف حسب السلالة، وفيه سلالات بتعتبر خطرة وليها قواعد أشد.', 'اسأل المستشفى البيطري أو مديرية الطب البيطري في محافظتك عن طريقة التقديم.']],
      ] },
  },
  {
    id: 'poisons', icon: 'warning-outline', minutes: 3, forWho: 'Dogs and cats',
    en: { title: 'Poisons at home and in the street', intro: 'Most poisonings happen fast. Knowing the common ones saves lives.',
      sections: [
        ['Food', ['Chocolate, grapes and raisins, onion and garlic, xylitol (sugar-free gum), cooked bones, alcohol and coffee.']],
        ['Home', ['Rat poison and insect sprays, cleaning products, and medicine for people.', 'Lilies are very dangerous for cats — even the pollen.']],
        ['In the street', ['Poisoned bait is sometimes left for street animals. Keep dogs on a lead and teach "leave it".',
          'Do not let your pet eat anything from the ground on walks.']],
        ['If you think your pet ate poison', ['Do not make your pet vomit unless a vet tells you to.', 'Take the packet and go to a 24-hour vet now.']],
      ] },
    ar: { title: 'السموم في البيت وفي الشارع', intro: 'أغلب حالات التسمم بتحصل بسرعة. لو عارف المشهور منها، ممكن تنقذ حياته.',
      sections: [
        ['أكل', ['الشوكولاتة، والعنب والزبيب، والبصل والتوم، والزيليتول (اللبان من غير سكر)، والعضم المطبوخ، والكحول والقهوة.']],
        ['في البيت', ['سم الفيران ورشاشات الحشرات، ومنظفات البيت، وأدوية البني آدمين.', 'زهرة الليلي خطيرة جدًا على القطط، حتى حبوب اللقاح بتاعتها.']],
        ['في الشارع', ['أحيانًا بيتساب أكل مسموم لحيوانات الشارع. خلي الكلب في الطوق وعلمه "سيبها".',
          'ماتسيبش أليفك ياكل أي حاجة من على الأرض وانتوا ماشيين.']],
        ['لو شاكك إنه أكل سم', ['ماتخليهوش يرجّع إلا لو الدكتور قالك.', 'خد العلبة وروح لدكتور ٢٤ ساعة حالًا.']],
      ] },
  },
  {
    id: 'first-meet', icon: 'paw-outline', minutes: 3, forWho: 'Dogs and cats',
    en: { title: 'Your first PawMatch meet-up', intro: 'A good first meeting is short, calm and on neutral ground.',
      sections: [
        ['Before', ['Check that both pets are vaccinated and treated for ticks and fleas. Ask the other owner too.', 'Choose a public, open place from Explore → Places, in daylight.', 'Tell a friend where you are going.']],
        ['Meeting', ['Dogs: meet on a loose lead, side by side, and walk together first. Short sniffs, then move on.',
          'Cats usually do not enjoy outings: meet the owner first, and introduce cats slowly at home over days.', 'Stop if you see stiff body, raised fur, growling or hissing.']],
        ['After', ['Keep the first meeting to 30–60 minutes.', 'Report any owner who behaves badly from their profile.']],
      ] },
    ar: { title: 'أول مقابلة على PawMatch', intro: 'أحسن أول مقابلة تكون قصيرة وهادية وفي مكان محايد.',
      sections: [
        ['قبلها', ['اتأكد إن الحيوانين متطعمين ومتعالجين من القراد والبراغيت. واسأل الصاحب التاني كمان.', 'اختار مكان عام ومفتوح من استكشف ← أماكن، وبالنهار.', 'قول لحد صاحبك انت رايح فين.']],
        ['في المقابلة', ['الكلاب: يتقابلوا والطوق مرخي، جنب بعض، وامشوا مع بعض الأول. شمّة قصيرة وكمّلوا.',
          'القطط غالبًا مابتحبش الخروج: قابل الصاحب الأول، وعرّف القطط على بعض في البيت بالراحة على أيام.', 'وقّف لو شفت جسم متخشب، أو شعر واقف، أو زمجرة، أو نفخ.']],
        ['بعدها', ['خلي أول مقابلة من ٣٠ لـ ٦٠ دقيقة.', 'بلّغ عن أي صاحب تصرف وحش من صفحته.']],
      ] },
  },
  {
    id: 'adopt-baladi', icon: 'home-outline', minutes: 3, forWho: 'Dogs and cats',
    en: { title: 'Adopting a street cat or baladi dog', intro: 'Street cats and baladi dogs are healthy, smart and loyal. The first weeks matter most.',
      sections: [
        ['First week', ['Visit a vet in the first days: check-up, deworming, ticks and fleas, and a vaccine plan.',
          'Keep the new pet apart from other pets until the vet says it is safe.', 'Give a quiet corner, food, water and (for cats) a litter box.']],
        ['Later', ['Spaying or neutering helps health and stops more homeless litters. Ask your vet about the right age.', 'Adoption on PawMatch is always free: never pay or ask money for a pet.']],
      ] },
    ar: { title: 'تبنّي قطة شارع أو كلب بلدي', intro: 'قطط الشارع والكلاب البلدي صحتهم كويسة وأذكيا وأوفيا. أول أسابيع هي الأهم.',
      sections: [
        ['أول أسبوع', ['روح للدكتور في أول أيام: كشف، ودوا ديدان، وعلاج قراد وبراغيت، وخطة تطعيم.',
          'خليه بعيد عن باقي الحيوانات لحد ما الدكتور يقول إنه آمن.', 'اديله ركن هادي، وأكل، ومية، و(للقطط) ليتر بوكس.']],
        ['بعد كده', ['التعقيم بيساعد صحته وبيمنع ولادات جديدة في الشارع. اسأل الدكتور عن السن المناسب.', 'التبني على PawMatch مجاني دايمًا: ماتدفعش ولا تطلب فلوس في أي حيوان.']],
      ] },
  },
];
