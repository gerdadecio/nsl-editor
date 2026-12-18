# frozen_string_literal: true

#   Copyright 2026 Australian National Botanic Gardens
#   This file is part of the NSL Editor.
#   Licensed under the Apache License, Version 2.0
require "test_helper"

# The Admin > Configuration page left a table open, so browsers put the rest
# of the layout inside it, including the Query Help and Query Examples
# containers. Clicking Query Help hid the admin page and the help with it,
# leaving a blank page.
#
# The page is parsed with Nokogiri::HTML5, which builds the same tree a
# browser does. assert_select's default HTML4 parser recovers differently.
class AdminConfigurationPageClosesItsTagsTest < ActionDispatch::IntegrationTest
  test "the layout's containers aren't inside the admin page" do
    sign_in_as_fake_user(username: "fred", full_name: "Fred Jones", groups: [ "admin" ]) do
      get admin_path
    end
    assert_response :success

    doc = Nokogiri::HTML5(response.body)
    assert_equal 1, doc.css("#admin-page").size
    %w[help-search-container example-search-container admin-info-panel-container].each do |id|
      assert_equal 1, doc.css("##{id}").size, "##{id} should be on the page"
      assert_empty doc.css("#admin-page ##{id}"), "##{id} should not be inside #admin-page"
    end
  end
end
