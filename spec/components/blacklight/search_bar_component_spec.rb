# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Blacklight::SearchBarComponent, type: :component do
  let(:instance) { described_class.new(url: search_action_url, search_state: search_state, advanced_search_url: '/advanced') }

  let(:search_action_url) { '/catalog' }
  let(:search_state) { Blacklight::SearchState.new({ q: 'testParamValue', f: { format: ['Book'] } }, blacklight_config) }
  let(:blacklight_config) do
    Blacklight::Configuration.new.configure do |config|
      config.view = { list: nil, abc: nil }
      config.add_search_field('test_field', label: 'Test Field')
    end
  end

  before do
    allow(vc_test_controller).to receive(:blacklight_config).and_return(blacklight_config)
  end

  describe 'search state' do
    subject(:render) { render_inline(instance) }

    it 'uses the search state for the query and hidden params' do
      expect(render.css("input[name='q'][value='testParamValue']")).to be_present
      expect(render.css("input[type='hidden'][name='f[format][]'][value='Book']")).to be_present
    end

    context 'when params are given' do
      let(:instance) { described_class.new(url: search_action_url, advanced_search_url: '/advanced', search_state: search_state, params: { q: 'other', f: { x: ['y'] } }) }

      it 'prefers the params' do
        expect(render.css("input[name='q'][value='other']")).to be_present
        expect(render.css("input[type='hidden'][name='f[x][]'][value='y']")).to be_present
        expect(render.css("input[type='hidden'][name='f[format][]']")).not_to be_present
      end
    end

    context 'when search_state is not given' do
      let(:instance) { described_class.new(url: search_action_url, advanced_search_url: '/advanced', params: { q: 'deprecated' }) }

      before do
        allow(Blacklight.deprecation).to receive(:warn)
      end

      it 'warns and still renders with the params' do
        expect(render.css("input[name='q'][value='deprecated']")).to be_present
        expect(Blacklight.deprecation).to have_received(:warn).with(/without search_state/)
      end
    end

    context 'when neither search_state nor params are given' do
      let(:instance) { described_class.new(url: search_action_url, advanced_search_url: '/advanced') }

      before do
        allow(Blacklight.deprecation).to receive(:warn)
        allow(vc_test_controller).to receive(:search_state).and_return(search_state)
      end

      it 'warns and falls back to helpers.search_state' do
        expect(render.css("input[name='q'][value='testParamValue']")).to be_present
        expect(render.css("input[type='hidden'][name='f[format][]'][value='Book']")).to be_present
        expect(Blacklight.deprecation).to have_received(:warn).with(/without search_state/)
      end
    end
  end

  context 'with the default button' do
    subject(:render) { render_inline(instance) }

    it 'renders the search field and a button' do
      expect(render.css("input[aria-label='#{I18n.t('blacklight.search.form.search.label')}']")).to be_present
      expect(render.css("button#search")).to be_present
    end
  end

  context 'when a button is passed in' do
    subject(:render) do
      render_inline(instance) do |c|
        c.with_search_button do
          vc_test_controller.view_context.tag.button "hello", id: 'custom_search'
        end
      end
    end

    it 'renders the search field and a button' do
      expect(render.css("input[aria-label='#{I18n.t('blacklight.search.form.search.label')}']")).to be_present
      expect(render.css("button#search")).not_to be_present
      expect(render.css("button#custom_search")).to be_present
    end
  end

  context 'with prepend' do
    subject(:render) do
      render_inline(instance) do |c|
        c.with_prepend { 'stuff before' }
      end
    end

    it 'renders the prepended value' do
      expect(render.to_html).to include 'stuff before'
    end
  end

  context 'with append' do
    subject(:render) do
      render_inline(instance) do |c|
        c.with_append { 'stuff after' }
      end
    end

    it 'renders the appended value' do
      expect(render.to_html).to include 'stuff after'
    end
  end

  context 'with extra inputs' do
    subject(:render) do
      render_inline(instance) do |c|
        c.with_before_input_group { vc_test_controller.view_context.tag.input name: 'foo' }
        c.with_before_input_group { vc_test_controller.view_context.tag.input name: 'bar' }
      end
    end

    it 'renders the extra inputs' do
      expect(render.css("input[name='foo']")).to be_present
      expect(render.css("input[name='bar']")).to be_present
    end
  end

  context 'with one search field' do
    subject(:render) { render_inline(instance) }

    it 'sets the rounded border class' do
      expect(render.css('.rounded-start')).to be_present
    end
  end

  context 'with multiple search fields' do
    subject(:render) { render_inline(instance) }

    let(:blacklight_config) do
      Blacklight::Configuration.new.configure do |config|
        config.view = { list: nil, abc: nil }
        config.add_search_field('test_field', label: 'Test Field')
        config.add_search_field('another_field', label: 'Another Field')
      end
    end

    it 'sets the rounded border class' do
      expect(render.css('.rounded-0')).to be_present
    end
  end

  describe 'advanced search link' do
    subject(:render) { render_inline(instance) }

    context 'when enabled (default)' do
      it 'renders the advanced search link' do
        expect(render.css("a.advanced_search.btn.btn-link[href='/advanced']")).to be_present
        expect(render.css("a.advanced_search").text).to eq('Advanced search')
      end
    end

    context 'when disabled via configuration' do
      let(:blacklight_config) do
        Blacklight::Configuration.new.configure do |config|
          config.advanced_search.enabled = false
        end
      end

      it 'does not render the advanced search link' do
        expect(render.css("a.advanced_search")).not_to be_present
      end
    end
  end
end
