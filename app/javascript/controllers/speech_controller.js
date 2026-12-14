import { Controller } from "@hotwired/stimulus"

const SPEECH_LOCALES = {
  ja: "ja-JP",
  en: "en-US",
  ml: "ml-IN",
  zh: "zh-CN",
  pt: "pt-PT",
  ru: "ru-RU",
  or: "or-IN"
}

// Speaks vocabulary words and example sentences using the browser Web Speech API.
export default class extends Controller {
  static targets = [ "status" ]

  speak(event) {
    const { text, lang } = event.currentTarget.dataset
    if (!text) return

    if (!("speechSynthesis" in window)) {
      this.setStatus("Speech audio is not supported in this browser.")
      return
    }

    window.speechSynthesis.cancel()

    const utterance = new SpeechSynthesisUtterance(text)
    utterance.lang = SPEECH_LOCALES[lang] || lang || "en-US"
    utterance.rate = 0.9

    utterance.onerror = () => {
      this.setStatus(`No speech voice installed for ${utterance.lang} on this device.`)
    }

    this.setStatus("")
    window.speechSynthesis.speak(utterance)
  }

  setStatus(message) {
    if (this.hasStatusTarget) {
      this.statusTarget.textContent = message
      this.statusTarget.hidden = message.length === 0
    }
  }
}
