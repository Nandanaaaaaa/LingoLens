from dataclasses import dataclass
import threading
import nltk
from nltk.corpus import wordnet
import torch
from transformers import AutoModelForSeq2SeqLM, AutoTokenizer
import pykakasi
from pypinyin import Style, pinyin
from indic_transliteration import sanscript


NLLB_LANGUAGE_CODES = {
    "en": "eng_Latn",
    "ja": "jpn_Jpan",
    "ml": "mal_Mlym",
    "zh": "zho_Hans",
    "pt": "por_Latn",
    "ru": "rus_Cyrl",
    "or": "ory_Orya",
}

CYRILLIC_TO_LATIN = {
    "а": "a", "б": "b", "в": "v", "г": "g", "д": "d", "е": "e", "ё": "yo",
    "ж": "zh", "з": "z", "и": "i", "й": "y", "к": "k", "л": "l", "м": "m",
    "н": "n", "о": "o", "п": "p", "р": "r", "с": "s", "т": "t", "у": "u",
    "ф": "f", "х": "kh", "ц": "ts", "ч": "ch", "ш": "sh", "щ": "shch",
    "ъ": "", "ы": "y", "ь": "", "э": "e", "ю": "yu", "я": "ya",
}

KANA_TO_IPA = {
    "ア": "a", "イ": "i", "ウ": "ɯ", "エ": "e", "オ": "o",
    "カ": "ka", "キ": "ki", "ク": "kɯ", "ケ": "ke", "コ": "ko",
    "サ": "sa", "シ": "ɕi", "ス": "sɯ", "セ": "se", "ソ": "so",
    "タ": "ta", "チ": "tɕi", "ツ": "tsɯ", "テ": "te", "ト": "to",
    "ナ": "na", "ニ": "ɲi", "ヌ": "nɯ", "ネ": "ne", "ノ": "no",
    "ハ": "ha", "ヒ": "çi", "フ": "ɸɯ", "ヘ": "he", "ホ": "ho",
    "マ": "ma", "ミ": "mi", "ム": "mɯ", "メ": "me", "モ": "mo",
    "ヤ": "ja", "ユ": "jɯ", "ヨ": "jo",
    "ラ": "ɾa", "リ": "ɾi", "ル": "ɾɯ", "レ": "ɾe", "ロ": "ɾo",
    "ワ": "wa", "ヲ": "o", "ン": "ɴ",
    "ガ": "ɡa", "ギ": "ɡi", "グ": "ɡɯ", "ゲ": "ɡe", "ゴ": "ɡo",
    "ザ": "dza", "ジ": "dʑi", "ズ": "dzɯ", "ゼ": "dze", "ゾ": "dzo",
    "ダ": "da", "ヂ": "dʑi", "ヅ": "dzɯ", "デ": "de", "ド": "do",
    "バ": "ba", "ビ": "bi", "ブ": "bɯ", "ベ": "be", "ボ": "bo",
    "パ": "pa", "ピ": "pi", "プ": "pɯ", "ペ": "pe", "ポ": "po",
}

# Explicit learner-friendly definitions for everyday objects that are ambiguous
# in WordNet (e.g., "mouse" -> computer mouse rather than rodent,
# "potted plant" -> houseplant rather than industrial plant).
CURATED_MEANINGS = {
    "cup": "A small open container used for drinking.",
    "mug": "A large cup with a handle, typically used for hot drinks like coffee or tea.",
    "glass": "A drinking container made of transparent glass.",
    "wine glass": "A stemmed glass used for drinking wine.",
    "bottle": "A container with a narrow neck used for storing liquids.",
    "kettle": "A container or electric appliance used for boiling water.",
    "toaster": "A kitchen appliance used for browning slices of bread.",
    "plate": "A flat dish from which food is eaten or served.",
    "bowl": "A round, deep dish used for holding food or liquids.",
    "spoon": "An eating utensil with a small shallow bowl and a handle.",
    "fork": "An eating utensil with prongs used for picking up food.",
    "knife": "A cutting tool or utensil with a sharp blade and a handle.",
    "cutting board": "A flat board on which food is placed to be chopped or sliced.",
    "pan": "A shallow metal container used for cooking food on a stove.",
    "frying pan": "A flat-bottomed pan used for frying food.",
    "pot": "A deep round cooking vessel with handles and often a lid.",
    "coffee maker": "An electrical appliance used to brew coffee.",
    "potted plant": "A living plant grown indoors or outdoors in a pot of soil.",
    "plant": "A living green organism such as a herb, shrub, or houseplant.",
    "flower": "The colorful blossom of a plant.",
    "vase": "A decorative container used for holding cut flowers.",
    "chair": "A piece of furniture with a back and four legs for one person to sit on.",
    "armchair": "A comfortable cushioned chair with side supports for your arms.",
    "dining table": "A large table where people sit together to eat meals.",
    "coffee table": "A low table placed in front of a sofa in a living room.",
    "sofa": "A long upholstered seat with a back and arms for two or more people.",
    "couch": "A comfortable sofa used for sitting or relaxing.",
    "bed": "A piece of furniture used for sleeping.",
    "desk": "A table used for studying, reading, writing, or working on a computer.",
    "lamp": "A device that gives off artificial light.",
    "ceiling fan": "An electric fan mounted on a ceiling to circulate air.",
    "television": "An electronic device with a screen for watching video broadcasts.",
    "remote": "A handheld wireless device used to control a TV or appliance from a distance.",
    "laptop": "A portable personal computer small enough to use on your lap.",
    "computer monitor": "A display screen connected to a computer.",
    "keyboard": "An input device with keys used for typing on a computer.",
    "mouse": "A handheld pointing device used to move a cursor on a computer screen.",
    "cell phone": "A portable wireless telephone used for calls, messaging, and apps.",
    "tablet": "A flat portable touchscreen computer larger than a smartphone.",
    "headphones": "A pair of small speakers worn over the ears to listen to audio privately.",
    "earbuds": "Tiny earphones fitted directly into the ear.",
    "speaker": "An electronic device that converts audio signals into sound.",
    "charger": "A device used to supply electrical power to recharge a battery.",
    "camera": "A device used for taking photographs or recording video.",
    "book": "A set of printed pages bound together for reading.",
    "notebook": "A pad of blank or ruled paper used for writing notes.",
    "glasses": "Lenses worn in a frame in front of the eyes to help you see clearly.",
    "sunglasses": "Tinted glasses worn to protect the eyes from bright sunlight.",
    "watch": "A small timepiece worn on the wrist.",
    "clock": "A device that measures and displays the time of day.",
    "backpack": "A bag with shoulder straps carried on the back.",
    "handbag": "A small bag carried by hand or over the shoulder for personal items.",
    "key": "A small shaped piece of metal used to open or lock a door.",
    "cap": "A soft hat with a curved brim at the front.",
    "hat": "A covering worn on the head.",
    "box": "A rigid container with flat sides used for storing or shipping items.",
    "carton": "A lightweight cardboard box or container used for packaging.",
    "pillow": "A soft cushion used to support the head while sleeping.",
    "cushion": "A soft stuffed pillow used on a sofa or chair for comfort.",
    "mirror": "A reflective glass surface that shows a clear image.",
    "sink": "A fixed basin with a water tap and drain used for washing.",
    "jar": "A wide-mouthed glass or plastic container with a lid for storing food.",
    "can": "A cylindrical metal container used for storing food or drinks.",
    "orange": "A round citrus fruit with sweet juicy segments and a bright orange peel.",
    "apple": "A round crisp fruit with red, green, or yellow skin.",
    "banana": "A long curved yellow fruit with soft sweet flesh.",
    "iron": "A handheld heated electrical appliance used to press wrinkles out of clothes.",
    "light bulb": "A glass bulb that produces light when electricity passes through it.",
    "extension cord": "A flexible power cable used to extend an electrical outlet.",
    "ruler": "A flat strip marked with units used to measure length or draw straight lines.",
    "eraser": "A small piece of rubber used to rub out pencil marks.",
    "stapler": "A small device used to fasten sheets of paper together with metal staples.",
    "ring": "A circular piece of jewelry worn on a finger.",
    "tree trunk": "The main woody stem of a tree supporting its branches and leaves.",
    "leaf": "A flat, usually green part of a plant that grows from a stem or branch.",
    "root": "The underground part of a plant that absorbs water and nutrients.",
    "stem": "The main upright stalk of a plant that supports leaves and flowers.",
    "petal": "One of the colorful outer parts of a flower.",
    "seed": "A small part of a plant from which a new plant can grow.",
    "heart": "The muscular organ that pumps blood through the body.",
    "brain": "The organ inside the head that controls thought, memory, and movement.",
    "lungs": "The pair of organs in the chest used for breathing air.",
    "stomach": "The internal organ where food is broken down and digested.",
    "cell": "The smallest basic structural and functional unit of a living organism.",
    "dna helix": "The twisted double-stranded molecule that carries genetic instructions in living things.",
}

PREFERRED_WORDNET_LEXNAMES = (
    "noun.artifact",
    "noun.food",
    "noun.plant",
    "noun.animal",
    "noun.object",
)


@dataclass(frozen=True)
class EnrichedVocabulary:
    label: str
    language_code: str
    translated_text: str
    transliteration: str | None
    ipa: str | None
    meaning: str
    example_sentence: str
    example_translation: str

    def to_dict(self) -> dict:
        return {
            "label": self.label,
            "language_code": self.language_code,
            "translated_text": self.translated_text,
            "transliteration": self.transliteration,
            "ipa": self.ipa,
            "meaning": self.meaning,
            "example_sentence": self.example_sentence,
            "example_translation": self.example_translation,
        }


class VocabularyEnricher:
    """
    Combines neural translation (NLLB-200), a lexical knowledge base (WordNet),
    and script-specific transliteration to build rich vocabulary cards.
    """

    def __init__(self, model_name: str = "facebook/nllb-200-distilled-600M") -> None:
        self.model_name = model_name
        self._lock = threading.Lock()
        self._tokenizer = None
        self._model = None
        self._kakasi = pykakasi.kakasi()
        self._wordnet_ready = self._ensure_wordnet()

    def enrich_many(self, labels: list[str], target_language: str) -> list[EnrichedVocabulary]:
        if target_language not in NLLB_LANGUAGE_CODES:
            raise ValueError(f"Unsupported language code: {target_language}")

        clean_labels = [label.strip().lower() for label in labels]
        wordnet_entries = [self._lookup_wordnet(label) for label in clean_labels]

        if target_language == "en":
            translated_words = [label.capitalize() for label in clean_labels]
            translated_examples = [example for _meaning, example in wordnet_entries]
        else:
            examples_en = [example for _meaning, example in wordnet_entries]
            combined = self._translate_batch(clean_labels + examples_en, target_language)
            midpoint = len(clean_labels)
            translated_words = combined[:midpoint]
            translated_examples = combined[midpoint:]

        results: list[EnrichedVocabulary] = []
        for label, (meaning, example_en), word_target, example_target in zip(
            clean_labels, wordnet_entries, translated_words, translated_examples
        ):
            results.append(
                EnrichedVocabulary(
                    label=label,
                    language_code=target_language,
                    translated_text=word_target,
                    transliteration=self._transliterate(word_target, target_language),
                    ipa=self._estimate_ipa(word_target, target_language),
                    meaning=meaning,
                    example_sentence=example_target,
                    example_translation=example_en,
                )
            )
        return results

    def enrich_one(self, label: str, target_language: str) -> EnrichedVocabulary:
        return self.enrich_many([label], target_language)[0]

    def _load_translation_model(self) -> None:
        if self._model is not None and self._tokenizer is not None:
            return

        with self._lock:
            if self._model is None or self._tokenizer is None:
                self._tokenizer = AutoTokenizer.from_pretrained(self.model_name)
                self._model = AutoModelForSeq2SeqLM.from_pretrained(self.model_name)
                self._model.eval()

    def _translate_batch(self, texts: list[str], target_language: str) -> list[str]:
        if not texts:
            return []

        self._load_translation_model()
        target_nllb = NLLB_LANGUAGE_CODES[target_language]

        with self._lock, torch.inference_mode():
            self._tokenizer.src_lang = NLLB_LANGUAGE_CODES["en"]
            inputs = self._tokenizer(texts, return_tensors="pt", padding=True)
            forced_bos_token_id = self._tokenizer.convert_tokens_to_ids(target_nllb)
            generated = self._model.generate(
                **inputs,
                forced_bos_token_id=forced_bos_token_id,
                num_beams=1,
                max_new_tokens=48,
            )
            return [
                decoded.strip()
                for decoded in self._tokenizer.batch_decode(generated, skip_special_tokens=True)
            ]

    def _lookup_wordnet(self, label: str) -> tuple[str, str]:
        article = "an" if label[:1].lower() in "aeiou" else "a"
        example = f"I see {article} {label} in the room."

        if label in CURATED_MEANINGS:
            return CURATED_MEANINGS[label], example

        if self._wordnet_ready:
            lookup_key = label.replace(" ", "_")
            synsets = wordnet.synsets(lookup_key, pos=wordnet.NOUN)

            if not synsets and " " in label:
                head_noun = label.split()[-1]
                synsets = wordnet.synsets(head_noun, pos=wordnet.NOUN)

            if synsets:
                primary = self._pick_physical_synset(synsets)
                definition = primary.definition().strip().capitalize()
                if not definition.endswith("."):
                    definition += "."
                return definition, example

        return f"An everyday object ({label}).", example

    @staticmethod
    def _pick_physical_synset(synsets):
        for lexname in PREFERRED_WORDNET_LEXNAMES:
            for synset in synsets:
                if synset.lexname() == lexname:
                    return synset
        return synsets[0]

    def _transliterate(self, text: str, language_code: str) -> str | None:
        if language_code == "ja":
            tokens = self._kakasi.convert(text)
            romaji = " ".join(item["hepburn"] for item in tokens if item["hepburn"]).strip()
            return romaji.capitalize() if romaji else None

        if language_code == "zh":
            syllables = [part[0] for part in pinyin(text, style=Style.TONE)]
            return " ".join(syllables).strip() or None

        if language_code == "ml":
            return sanscript.transliterate(text, sanscript.MALAYALAM, sanscript.IAST)

        if language_code == "or":
            return sanscript.transliterate(text, sanscript.ORIYA, sanscript.IAST)

        if language_code == "ru":
            result = "".join(CYRILLIC_TO_LATIN.get(ch, ch) for ch in text.lower())
            return result.capitalize()

        return None

    def _estimate_ipa(self, text: str, language_code: str) -> str | None:
        if language_code == "ja":
            kana = "".join(item["kana"] for item in self._kakasi.convert(text))
            ipa_chars: list[str] = []
            for idx, ch in enumerate(kana):
                if ch == "ッ" and idx + 1 < len(kana):
                    next_phoneme = KANA_TO_IPA.get(kana[idx + 1], "")
                    if next_phoneme:
                        ipa_chars.append(next_phoneme[0])
                elif ch == "ー" and ipa_chars:
                    ipa_chars.append("ː")
                elif ch in KANA_TO_IPA:
                    ipa_chars.append(KANA_TO_IPA[ch])
            joined = "".join(ipa_chars)
            return f"/{joined}/" if joined else None

        return None

    @staticmethod
    def _ensure_wordnet() -> bool:
        try:
            wordnet.synsets("cup")
            return True
        except LookupError:
            try:
                nltk.download("wordnet", quiet=True)
                nltk.download("omw-1.4", quiet=True)
                wordnet.synsets("cup")
                return True
            except Exception:
                return False
