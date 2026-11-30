# frozen_string_literal: true

RSpec.describe Blacklight::NestedOpenStructWithHashAccess do
  subject(:ostruct) { described_class.new(Blacklight::OpenStructWithHashAccess) }

  describe '#key' do
    context 'with an object provided by the initializer' do
      subject(:ostruct) { described_class.new(Blacklight::OpenStructWithHashAccess, a: { b: 1 }) }

      it 'copies the key to the initialized value' do
        expect(ostruct.a).to have_attributes key: :a, b: 1
      end
    end

    context 'with an object provided through assignment' do
      it 'copies the key to the initialized value' do
        ostruct.a!

        expect(ostruct.a).to have_attributes key: :a
      end
    end
  end

  describe "#deep_dup" do
    it "preserves the current class" do
      expect(described_class.new(described_class).deep_dup).to be_a described_class
    end

    it "preserves the default proc" do
      nested = described_class.new Hash

      copy = nested.deep_dup
      copy.a[:b] = 1
      expect(copy.a[:b]).to eq 1
    end
  end

  describe '#<<' do
    subject(:ostruct) { described_class.new(Blacklight::Configuration::Field) }

    it 'includes the key in the hash' do
      ostruct << :blah
      expect(ostruct.blah).to have_attributes(key: :blah)
    end
  end

  describe 'adding new parameters' do
    subject(:ostruct) { described_class.new(Blacklight::Configuration::Field) }

    it 'strips the trailing !' do
      ostruct.blah!
      expect(ostruct.blah).to have_attributes(key: :blah)
      expect(ostruct.keys).to eq [:blah]
    end

    it 'supports direct assignment' do
      ostruct.blah = '123'
      expect(ostruct.blah).to eq '123'
      expect(ostruct.keys).to eq [:blah]
    end
  end
end
