# frozen_string_literal: true

RSpec.describe Blacklight::Component, type: :component do
  describe 'template overrides' do
    let(:component_class) { Blacklight::System::ModalComponent }

    before do
      component_class.reset_compiler!
      ViewComponent::CompileCache.invalidate!

      component_class.class_eval do
        undef :call if method_defined?(:call)
      end
    end

    after do
      component_class.reset_compiler!
      ViewComponent::CompileCache.invalidate!

      component_class.class_eval do
        undef :call if method_defined?(:call)
      end
    end

    context "without overrides" do
      it "renders the engine template" do
        render_inline(component_class.new)
        expect(page).to have_css('.modal-header')
      end
    end

    context "with overrides" do
      around do |ex|
        FileUtils.mkdir_p(Rails.root.join('app/components/blacklight/system'))
        Rails.root.join("app/components/blacklight/system/modal_component.html.erb").open("w") do |f|
          f.puts '<div class="custom-modal">Overridden</div>'
        end

        ex.run
      ensure
        Rails.root.join('app/components/blacklight/system/modal_component.html.erb').unlink
      end

      it "renders to application template" do
        render_inline(component_class.new)
        expect(page).to have_css('.custom-modal')
      end
    end
  end

  describe '.new_with_document' do
    let(:document) { SolrDocument.new(id: 'abc') }

    context 'when the initializer accepts a document keyword' do
      let(:component_class) do
        Class.new(ViewComponent::Base) do
          attr_reader :document, :title

          def initialize(title:, document: nil)
            @title = title
            @document = document
          end
        end
      end

      it 'passes the document' do
        instance = described_class.new_with_document(component_class, document, title: 'x')
        expect(instance).to have_attributes(document: document, title: 'x')
      end
    end

    context 'when the initializer accepts arbitrary keywords' do
      let(:component_class) do
        Class.new(ViewComponent::Base) do
          attr_reader :kwargs

          def initialize(**kwargs)
            @kwargs = kwargs
          end
        end
      end

      it 'passes the document' do
        instance = described_class.new_with_document(component_class, document, title: 'x')
        expect(instance.kwargs).to eq(document: document, title: 'x')
      end
    end

    context 'when the initializer does not accept a document keyword' do
      let(:component_class) do
        Class.new(ViewComponent::Base) do
          attr_reader :title

          def initialize(title:)
            @title = title
          end
        end
      end

      before do
        allow(Blacklight.deprecation).to receive(:warn)
      end

      it 'omits the document and warns once per class' do
        2.times do
          expect(described_class.new_with_document(component_class, document, title: 'x').title).to eq 'x'
        end
        expect(Blacklight.deprecation).to have_received(:warn).with(/should accept a `document:` keyword/).once
      end
    end
  end
end
