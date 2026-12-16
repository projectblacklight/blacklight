# frozen_string_literal: true

RSpec.describe 'Voice search', :js do
  context 'when the browser supports speech recognition' do
    before do
      # Replace the browser's speech recognition with a fake that "hears" the word "history"
      page.driver.browser.execute_cdp(
        'Page.addScriptToEvaluateOnNewDocument',
        source: <<~JS
          window.SpeechRecognition = class extends EventTarget {
            start() {
              setTimeout(() => {
                const event = new Event('result')
                event.results = [Object.assign([{ transcript: 'history' }], { isFinal: true })]
                this.dispatchEvent(event)
                this.dispatchEvent(new Event('end'))
              }, 500)
            }
            stop() {}
          }
        JS
      )
    end

    it 'searches for the spoken words' do
      visit root_path

      expect(page).to have_css('.voice-search-btn .blacklight-icons-mic')
      expect(page).to have_no_css('.voice-search-btn .blacklight-icons-mic_fill')

      click_on 'Search by voice'

      expect(page).to have_css('.voice-search-btn[aria-pressed="true"] .blacklight-icons-mic_fill')
      expect(page).to have_no_css('.voice-search-btn .blacklight-icons-mic')

      expect(page).to have_css('.constraint-value', text: 'history')
      expect(page).to have_field('q', with: 'history')
    end
  end

  context 'when recognition is stopped without a final result (as in Safari)' do
    before do
      # A fake that hears "history" but never marks it final, and only ends when stopped
      page.driver.browser.execute_cdp(
        'Page.addScriptToEvaluateOnNewDocument',
        source: <<~JS
          window.SpeechRecognition = class extends EventTarget {
            start() {
              const event = new Event('result')
              event.results = [Object.assign([{ transcript: 'history' }], { isFinal: false })]
              this.dispatchEvent(event)
            }
            stop() { this.dispatchEvent(new Event('end')) }
          }
        JS
      )
    end

    it 'searches for the spoken words when the button is clicked again' do
      visit root_path

      click_on 'Search by voice'
      expect(page).to have_field('q', with: 'history')
      expect(page).to have_css('.voice-search-btn[aria-pressed="true"]')

      click_on 'Search by voice'

      expect(page).to have_css('.constraint-value', text: 'history')
    end
  end

  context 'when the browser does not support speech recognition' do
    before do
      page.driver.browser.execute_cdp(
        'Page.addScriptToEvaluateOnNewDocument',
        source: 'delete window.SpeechRecognition; delete window.webkitSpeechRecognition'
      )
    end

    it 'does not show the voice search button' do
      visit root_path

      expect(page).to have_button('Search by voice', visible: :hidden)
      expect(page).to have_no_button('Search by voice')
    end
  end
end
