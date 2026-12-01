# frozen_string_literal: true

require 'spec_helper'

RSpec.describe "Requesting a page beyond what the search backend can serve" do
  it "responds with 400 Bad Request" do
    get "/catalog?q=&page=629880984"
    expect(response).to have_http_status :bad_request
  end
end
