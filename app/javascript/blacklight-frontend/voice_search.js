// Fills in the search field using the browser's SpeechRecognition API and submits the search.
// See https://developer.mozilla.org/en-US/docs/Web/API/SpeechRecognition

import Core from 'blacklight-frontend/core'

const VoiceSearch = (() => {
  const SpeechRecognition =
    window.SpeechRecognition || window.webkitSpeechRecognition
  let recognition = null

  const setListening = (button, listening) => {
    button.classList.toggle('active', listening)
    button.setAttribute('aria-pressed', listening)
  }

  const start = (button) => {
    const form = button.closest('form')
    const input = form.querySelector('.search-q')

    recognition = new SpeechRecognition()
    recognition.lang = document.documentElement.lang
    recognition.interimResults = true

    let heard = false

    recognition.addEventListener('result', (event) => {
      heard = true
      input.value = Array.from(event.results)
        .map((result) => result[0].transcript)
        .join('')
    })
    // Submit on 'end' rather than on a final result: Safari doesn't mark the last
    // result as final when recognition is stopped by clicking the button.
    recognition.addEventListener('end', () => {
      setListening(button, false)
      recognition = null
      if (heard) form.requestSubmit()
    })

    setListening(button, true)
    recognition.start()
  }

  document.addEventListener('click', (e) => {
    const button = e.target.closest('[data-blacklight-voice-search]')
    if (!button) return

    if (recognition) {
      recognition.stop()
    } else {
      start(button)
    }
  })

  Core.onLoad(() => {
    if (!SpeechRecognition) return

    document
      .querySelectorAll('[data-blacklight-voice-search]')
      .forEach((button) => (button.hidden = false))
  })

  return { start }
})()

export default VoiceSearch
