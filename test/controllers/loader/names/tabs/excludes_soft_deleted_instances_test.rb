# frozen_string_literal: true

#   Copyright 2015 Australian National Botanic Gardens
#   This file is part of the NSL Editor.
#   Licensed under the Apache License, Version 2.0
#
require "test_helper"

# NSL-6072: the loader never offers a soft-deleted instance as a
# misapplication choice or as an existing instance to use.
class LoaderNameTabsExcludeSoftDeletedInstancesTest < ActionDispatch::IntegrationTest
  SIMPLE_NAME = "Softdeletia instantia"

  setup do
    # metrosideros_costata_gaertn has live instances and the
    # a_soft_deleted_instance fixture.
    @name = names(:metrosideros_costata_gaertn)
    @name.update_columns(simple_name: SIMPLE_NAME)
    @soft_deleted = instances(:a_soft_deleted_instance)
    @live = @name.instances.where(deleted_at: nil)
      .reject { |instance| instance.instance_type.relationship? }
    assert @live.any?, "the name needs a live non-relationship instance"
  end

  test "misapplication choices exclude soft-deleted instances" do
    loader_name = loader_names(:misapp_no_parent)
    loader_name.update_columns(simple_name: SIMPLE_NAME, synonym_type: "misapplied")

    sign_in_as_fake_user(groups: [ "batch-loader" ]) do
      get loader_name_tab_path(id: loader_name.id, tab: "tab_details"),
        headers: { "Accept" => "application/javascript" }
    end

    assert_response :success
    assert_select instance_id_field(@live.first.id), 1
    assert_select instance_id_field(@soft_deleted.id), 0
  end

  test "use-existing-instance choices exclude soft-deleted instances" do
    match = loader_name_matches(:match_zzz_test_parent_with_match)
    match.update_columns(name_id: @name.id)

    sign_in_as_fake_user(groups: [ "batch-loader" ]) do
      get loader_name_matches_use_existing_instance_form_path(id: match.id), xhr: true
    end

    assert_response :success
    assert_match "ref-instance-#{@live.first.id}", response.body
    assert_no_match "ref-instance-#{@soft_deleted.id}", response.body
  end

  private

  # The hidden instance_id field on each misapplication Add/Remove form.
  def instance_id_field(id)
    "input[type='hidden'][name='loader_name_match[instance_id]'][value='#{id}']"
  end
end
