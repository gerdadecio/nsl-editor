# frozen_string_literal: true

#   Copyright 2015 Australian National Botanic Gardens
#   This file is part of the NSL Editor.
#   Licensed under the Apache License, Version 2.0

require "test_helper"

# The "Show higher ranks" box under the Parent field is offered on phrase
# names only, and is wired into the Parent field's live params.
class NameEditTabShowHigherRanksDisplayTest < ActionDispatch::IntegrationTest
  def show_edit_tab(name)
    sign_in_as_fake_user(
      username: "fred",
      full_name: "Fred Jones",
      groups: [ "edit" ]
    ) do
      get name_tab_path(id: name.id, tab: "tab_edit"),
        headers: { "Accept" => "application/javascript" }
    end
  end

  test "phrase name edit form shows the Show higher ranks box" do
    show_edit_tab(names(:darwinia_sp_7))
    assert_response :success
    assert_select "input[type=checkbox]#name-parent-allow-higher-ranks", 1
    assert_select "label[for=name-parent-allow-higher-ranks]", "Show higher ranks"
    assert_select "div[data-autocomplete-live-params-value*='allow_higher_ranks']", 1
  end

  # Picking a parent with no family (above family rank) clears Family;
  # name_parent_family_controller.js then fills in and shows this note.
  test "phrase name edit form has the hidden family cleared note" do
    show_edit_tab(names(:darwinia_sp_7))
    assert_response :success
    assert_select "p#name-family-cleared-note.hidden", 1
    assert_select "div[data-controller='name-parent-family']" \
                  "[data-action*='autocomplete.change@document->name-parent-family#hideNoteOnceFamilySet']", 1
  end

  test "scientific name edit form does not show the Show higher ranks box" do
    show_edit_tab(names(:another_species))
    assert_response :success
    assert_select "#name-parent-allow-higher-ranks", false
    assert_select "div[data-autocomplete-live-params-value*='allow_higher_ranks']", false
  end
end
