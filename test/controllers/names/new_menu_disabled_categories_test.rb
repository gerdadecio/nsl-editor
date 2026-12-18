# frozen_string_literal: true

#   Copyright 2015 Australian National Botanic Gardens
#   This file is part of the NSL Editor.
#   Licensed under the Apache License, Version 2.0
require "test_helper"

# NSL-6078: a dataset can turn name categories off (name_category.enabled).
# Their items leave the New > Name menu and can't be opened by URL.
class NamesNewMenuDisabledCategoriesTest < ActionDispatch::IntegrationTest
  def hide_cultivars
    NameCategory.where(rdf_id: [ "cultivar", "cultivar-hybrid" ]).update_all(enabled: false)
  end

  def menu_links(groups: [ "edit" ])
    sign_in_as_fake_user(username: "fred", full_name: "Fred Jones", groups: groups) do
      get search_path
    end
    assert_response :success
    css_select("#create-name-dropdown-submenu a").map { |link| link.text.strip }
  end

  def get_js(path)
    sign_in_as_fake_user(username: "fred", full_name: "Fred Jones", groups: [ "edit" ]) do
      get path, headers: { "Accept" => "application/javascript" }, xhr: true
    end
  end

  test "menu lists every item when every category is enabled" do
    assert_equal [
      "Scientific name", "Scientific name family or above", "Phrase name",
      "Named Hybrid", "Hybrid formula name", "Hybrid formula unknown 2nd parent name",
      "Cultivar hybrid name", "Cultivar name",
      "Other name"
    ], menu_links
  end

  test "menu leaves out disabled categories" do
    hide_cultivars
    links = menu_links
    assert_not_includes links, "Cultivar name"
    assert_not_includes links, "Cultivar hybrid name"
    assert_includes links, "Scientific name family or above"
    assert_select "#create-name-dropdown-submenu li.divider", 2
  end

  test "new row for a disabled category is not found" do
    hide_cultivars
    get_js(name_new_row_path(type: "cultivar"))
    assert_response :not_found
  end

  test "new form for a disabled category is not found" do
    hide_cultivars
    get_js(new_name_with_category_and_random_id_path(category: "cultivar-hybrid", random_id: "123"))
    assert_response :not_found
  end

  test "edit tab hides the convert button when its target category is disabled" do
    name = names(:a_cultivar)
    show_edit_tab = lambda do
      sign_in_as_fake_user(username: "fred", full_name: "Fred Jones", groups: [ "edit" ]) do
        get name_tab_path(id: name.id, tab: "tab_edit"), headers: { "Accept" => "application/javascript" }
      end
      assert_response :success
    end
    show_edit_tab.call
    assert_select "a.change-name-category-on-edit-tab", /Convert to cultivar hybrid/
    hide_cultivars
    show_edit_tab.call
    assert_select "a.change-name-category-on-edit-tab", false
  end

  test "edit as a disabled category is not found" do
    hide_cultivars
    get_js(name_edit_as_category_path(id: names(:a_cultivar).id, tab: "tab_edit", new_category: NameCategory::CULTIVAR_HYBRID_CATEGORY))
    assert_response :not_found
  end

  test "new form ignores a type query param that names another item" do
    hide_cultivars
    get_js(new_name_with_category_and_random_id_path(category: "cultivar", random_id: "123", type: "scientific"))
    assert_response :not_found
  end

  test "new row for a category still offered works" do
    hide_cultivars
    get_js(name_new_row_path(type: "scientific-family-or-above"))
    assert_response :success
  end
end
