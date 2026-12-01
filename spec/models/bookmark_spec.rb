# frozen_string_literal: true

RSpec.describe Bookmark do
  subject(:bookmark) do
    b = described_class.new(user: user)
    b.document = SolrDocument.new(id: 'u001')
    b
  end

  let(:user) { create_user email: 'xyz@example.com', password: 'xyz12345' }

  it "is valid" do
    expect(bookmark).to be_valid
  end

  it "belongs to user" do
    expect(described_class.reflect_on_association(:user)).not_to be_nil
  end

  it "is valid after saving" do
    bookmark.save
    expect(bookmark).to be_valid
  end

  describe "#document_type" do
    it "is the class of the solr document" do
      expect(bookmark.document_type).to eq SolrDocument
    end
  end

  describe "#document" do
    it "is a SolrDocument with just an id field" do
      expect(bookmark.document).to be_a SolrDocument
      expect(bookmark.document.id).to eq 'u001'
    end
  end
end
