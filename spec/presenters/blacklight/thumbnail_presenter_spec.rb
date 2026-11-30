# frozen_string_literal: true

RSpec.describe Blacklight::ThumbnailPresenter, type: :presenter do
  include Capybara::RSpecMatchers

  let(:view_context) { controller.view_context }
  let(:config) { Blacklight::Configuration.new.view_config(:index) }
  let(:presenter) { described_class.new(document, view_context, config) }
  let(:document) { SolrDocument.new }

  describe "#exists?" do
    subject { presenter.exists? }

    context "when thumbnail_method is configured" do
      let(:config) do
        Blacklight::OpenStructWithHashAccess.new(thumbnail_method: :xyz)
      end

      it { is_expected.to be true }
    end

    context "when thumbnail_field is configured as a single field" do
      let(:config) do
        Blacklight::OpenStructWithHashAccess.new(thumbnail_field: :xyz)
      end

      context "when the field exists in the document" do
        let(:document) { SolrDocument.new('xyz' => 'image.png') }

        it { is_expected.to be true }
      end

      context "when the field is missing from the document" do
        it { is_expected.to be false }
      end
    end

    context "when thumbnail_field is configured as an array of fields" do
      let(:config) do
        Blacklight::OpenStructWithHashAccess.new(thumbnail_field: [:rst, :uvw, :xyz])
      end

      context "when the field exists in the document" do
        let(:document) { SolrDocument.new('xyz' => 'image.png') }

        it { is_expected.to be true }
      end
    end

    context "when default_thumbnail is configured" do
      let(:config) do
        Blacklight::OpenStructWithHashAccess.new(default_thumbnail: 'image.png')
      end

      context "when the field exists in the document" do
        it { is_expected.to be true }
      end
    end

    context "without any configured options" do
      it { is_expected.to be_falsey }
    end
  end

  describe "#url" do
    subject { presenter.url }

    context "when thumbnail_field is configured" do
      let(:config) do
        Blacklight::OpenStructWithHashAccess.new(thumbnail_field: :xyz)
      end

      context "when the field exists in the document" do
        let(:document) { SolrDocument.new('xyz' => 'http://example.com/some.jpg') }

        it { is_expected.to eq 'http://example.com/some.jpg' }
      end

      context "when the field is missing from the document" do
        it { is_expected.to be_nil }
      end
    end

    context "when thumbnail_field is configured as an array of fields" do
      let(:config) do
        Blacklight::OpenStructWithHashAccess.new(thumbnail_field: [:rst, :uvw, :xyz])
      end
      let(:document) { SolrDocument.new('xyz' => 'http://example.com/some.jpg') }

      it { is_expected.to eq 'http://example.com/some.jpg' }
    end

    context "when thumbnail_field is configured with an accessor" do
      let(:config) do
        Blacklight::OpenStructWithHashAccess.new(thumbnail_field: Blacklight::Configuration::Field.new(field: :computed_thumbnail, accessor: true))
      end

      before do
        document.define_singleton_method(:computed_thumbnail) { 'http://example.com/computed.jpg' }
      end

      it { is_expected.to eq 'http://example.com/computed.jpg' }
    end

    context "when both thumbnail_method and thumbnail_field are configured" do
      let(:config) do
        Blacklight::OpenStructWithHashAccess.new(thumbnail_method: :xyz, thumbnail_field: :xyz)
      end
      let(:document) { SolrDocument.new('xyz' => 'http://example.com/some.jpg') }

      it { is_expected.to eq 'http://example.com/some.jpg' }
    end

    context "when only thumbnail_method is configured" do
      let(:config) do
        Blacklight::OpenStructWithHashAccess.new(thumbnail_method: :xyz)
      end

      it { is_expected.to be_nil }
    end

    context "when only default_thumbnail is configured" do
      let(:config) do
        Blacklight::OpenStructWithHashAccess.new(default_thumbnail: 'image.png')
      end

      it { is_expected.to be_nil }
    end
  end

  describe "#thumbnail_tag" do
    subject(:thumbnail_tag) { presenter.thumbnail_tag }

    context "when thumbnail_method is configured" do
      let(:config) do
        Blacklight::OpenStructWithHashAccess.new(thumbnail_method: :xyz)
      end

      context "when the method returns a value" do
        before do
          allow(view_context).to receive_messages(xyz: "some-thumbnail")
        end

        it "calls the provided thumbnail method" do
          allow(view_context).to receive(:link_to_document).with(document, "some-thumbnail", {})
                                                           .and_return("link")
          expect(thumbnail_tag).to eq "link"
          expect(view_context).to have_received(:xyz)
        end

        context "when url options have :suppress_link" do
          subject(:thumbnail_tag) { presenter.thumbnail_tag({}, suppress_link: true) }

          it "does not link to the document" do
            expect(thumbnail_tag).to eq "some-thumbnail"
          end
        end
      end

      context "when no value is returned from the thumbnail method" do
        before do
          allow(view_context).to receive_messages(xyz: nil)
        end

        it { is_expected.to be_nil }
      end
    end

    context "when thumbnail_field is configured" do
      let(:config) do
        Blacklight::OpenStructWithHashAccess.new(thumbnail_field: :xyz)
      end

      it "creates an image tag from the given field" do
        allow(document).to receive(:fetch).with(:xyz, nil).and_return("http://example.com/some.jpg")
        allow(view_context).to receive(:image_tag).with("http://example.com/some.jpg", {}).and_return('<img src="image.jpg">')
        allow(view_context).to receive(:link_to_document)
        thumbnail_tag
        expect(view_context).to have_received(:link_to_document).with(document, '<img src="image.jpg">', {})
      end

      it "returns nil if no thumbnail is in the document" do
        expect(thumbnail_tag).to be_nil
      end
    end

    context "when thumbnail_field is configured as an array of fields" do
      let(:config) do
        Blacklight::OpenStructWithHashAccess.new(thumbnail_field: [:rst, :uvw, :xyz])
      end

      context "when the field exists in the document" do
        let(:document) { SolrDocument.new(xyz: 'http://example.com/some.jpg') }

        it "creates an image tag from the given field" do
          allow(view_context).to receive(:image_tag).with("http://example.com/some.jpg", {}).and_return('<img src="image.jpg">')
          allow(view_context).to receive(:link_to_document).and_return('<a><img></a>')
          expect(presenter.thumbnail_tag).to eq '<a><img></a>'
          expect(view_context).to have_received(:link_to_document).with(document, '<img src="image.jpg">', {})
        end
      end
    end

    context "when default_thumbnail is configured" do
      context "when it is a string" do
        let(:config) do
          Blacklight::OpenStructWithHashAccess.new(default_thumbnail: 'image.png')
        end

        it "creates an image tag for the given asset" do
          allow(view_context).to receive(:image_tag).with('image.png', {}).and_return('<img src="image.jpg">')
          expect(presenter.thumbnail_tag({}, suppress_link: true)).to eq '<img src="image.jpg">'
        end
      end

      context "when it is a symbol" do
        let(:config) do
          Blacklight::OpenStructWithHashAccess.new(default_thumbnail: :get_a_default_thumbnail)
        end

        it "calls that helper method" do
          allow(view_context).to receive(:get_a_default_thumbnail).with(document, {}).and_return('<img src="image.jpg">')
          expect(presenter.thumbnail_tag({}, suppress_link: true)).to eq '<img src="image.jpg">'
        end
      end

      context "when it is a proc" do
        let(:config) do
          Blacklight::OpenStructWithHashAccess.new(default_thumbnail: ->(_, _) { '<img src="image.jpg">' })
        end

        it "calls that lambda" do
          expect(presenter.thumbnail_tag({}, suppress_link: true)).to eq '<img src="image.jpg">'
        end
      end
    end

    context "when a thumbnail and a default_thumbnail are both configured" do
      subject(:thumbnail_tag) { presenter.thumbnail_tag(image_options, suppress_link: true) }

      let(:view_context) { ActionView::Base.empty }
      let(:image_options) { { alt: '' } }
      let(:document) { SolrDocument.new(xyz: 'http://example.com/some.jpg') }
      let(:config) do
        Blacklight::OpenStructWithHashAccess.new(thumbnail_field: :xyz, default_thumbnail: 'http://example.com/default.png')
      end

      it "renders the default thumbnail and the thumbnail together, so the default can show until the thumbnail loads" do
        expect(thumbnail_tag).to have_css '.thumbnail-stack .thumbnail-fallback img[src="http://example.com/default.png"]'
        expect(thumbnail_tag).to have_css '.thumbnail-stack > img[src="http://example.com/some.jpg"]'
      end

      it "puts the thumbnail last, so it paints over the default thumbnail" do
        expect(thumbnail_tag).to have_css '.thumbnail-stack > .thumbnail-fallback:first-child + img:last-child'
      end

      it "leaves the default thumbnail out of the accessibility tree" do
        expect(thumbnail_tag).to have_css '.thumbnail-fallback[aria-hidden="true"]'
      end

      context "with an id in the image options" do
        let(:image_options) { { alt: '', id: 'thumb' } }

        it "keeps the id on the thumbnail alone" do
          expect(thumbnail_tag).to have_css 'img#thumb[src="http://example.com/some.jpg"]'
          expect(thumbnail_tag).to have_css '[id="thumb"]', count: 1
        end
      end

      context "when the document has no thumbnail" do
        let(:document) { SolrDocument.new }

        it "renders the default thumbnail alone" do
          expect(thumbnail_tag).to have_css 'img[src="http://example.com/default.png"]'
          expect(thumbnail_tag).to have_no_css '.thumbnail-stack'
        end

        context "with an id in the image options" do
          let(:image_options) { { alt: '', id: 'thumb' } }

          it "keeps the id on the default thumbnail" do
            expect(thumbnail_tag).to have_css 'img#thumb[src="http://example.com/default.png"]'
          end
        end
      end
    end

    context "when no thumbnail is configured" do
      it { is_expected.to be_nil }
    end
  end
end
