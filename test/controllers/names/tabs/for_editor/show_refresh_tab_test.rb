# frozen_string_literal: true

#   Copyright 2015 Australian National Botanic Gardens
#
#   This file is part of the NSL Editor.
#
#   Licensed under the Apache License, Version 2.0 (the "License");
#   you may not use this file except in compliance with the License.
#   You may obtain a copy of the License at
#
#   http://www.apache.org/licenses/LICENSE-2.0
#
#   Unless required by applicable law or agreed to in writing, software
#   distributed under the License is distributed on an "AS IS" BASIS,
#   WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
#   See the License for the specific language governing permissions and
#   limitations under the License.
#
require "test_helper"

# Single controller test.
class NameShowRefreshTabForEditorTest < ActionDispatch::IntegrationTest
  setup do
    @name = names(:a_species)
  end

  test "should show refresh tab" do
    sign_in_as_fake_user(
      username: "fred",
      full_name: "Fred Jones",
      groups: [ "edit" ]
    ) do
      get name_tab_path(id: @name.id, tab: "tab_more"),
        headers: { "Accept" => "application/javascript" }
    end
    assert_response :success
    assert_select "li a#name-refresh-tab",
                  "Refresh",
                  "Should show 'Refresh' tab."
  end

  test "confirm refresh children link should show the busy indicator" do
    Name.stub_any_instance(:sub_tree_size, 1) do
      sign_in_as_fake_user(
        username: "fred",
        full_name: "Fred Jones",
        groups: [ "edit" ]
      ) do
        get name_tab_path(id: @name.id, tab: "tab_refresh"),
          headers: { "Accept" => "application/javascript" }
      end
    end
    assert_response :success
    assert_select "a#confirm-name-refresh-children-button[data-controller='busy-indicator']" \
                  "[data-action='busy-indicator#start'][data-disable='true']" \
                  "[data-busy-indicator-disable-value='confirm-name-refresh-children-button cancel-refresh-children-link name-refresh-tab']" \
                  "[data-busy-indicator-empty-value='search-result-details-error-message-container']" \
                  "[data-busy-indicator-show-value='refresh-children-spinner']",
                  true
    assert_select "div#refresh-children-spinner.hidden", /Refreshing/
  end
end
