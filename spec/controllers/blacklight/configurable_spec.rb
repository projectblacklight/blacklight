# frozen_string_literal: true

RSpec.describe Blacklight::Configurable do
  subject(:configurable_class) do
    Class.new do
      include Blacklight::Configurable

      def some_existing_action
        1
      end
    end
  end

  describe ".add_show_tools_partial" do
    it "defines an action method" do
      configurable_class.blacklight_config.add_show_tools_partial :xyz
      expect(configurable_class.new).to respond_to :xyz
    end

    it "does not replace an existing method" do
      configurable_class.blacklight_config.add_show_tools_partial :some_existing_action
      expect(configurable_class.new.some_existing_action).to eq 1
    end

    it "allows the configuration to opt out of creating a method" do
      configurable_class.blacklight_config.add_show_tools_partial :some_missing_action, define_method: false
      expect(configurable_class.new).not_to respond_to :some_missing_action
    end
  end
end
