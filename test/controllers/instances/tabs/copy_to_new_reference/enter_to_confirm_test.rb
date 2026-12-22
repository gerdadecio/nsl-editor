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

# The copy to new reference tab's Copy link reveals Confirm/Cancel through
# confirm-action (replacing copy_instance_link_clicked.js), and Enter on the
# form goes through the same steps via enter-to-confirm (replacing
# copy_instance_for_name.js, whose #copy-instance-for-name-form selector
# never matched: form_for ignores a top-level id option).
class InstanceCopyToNewReferenceTabEnterToConfirmTest < ActionDispatch::IntegrationTest
  setup do
    @instance = instances(:triodia_in_brassard)
  end

  test "should wire the copy link and form for confirm-action and enter-to-confirm" do
    sign_in_as_fake_user(groups: [ "edit" ]) do
      get instance_tab_path(@instance, tab: "tab_copy_to_new_reference"),
          params: { "row-type" => "instance_as_part_of_concept_record" },
          xhr: true
    end

    assert_response :success
    form = "form.edit_instance[data-controller='enter-to-confirm']" \
           "[data-action='keydown.enter->enter-to-confirm#press']"
    assert_select form, count: 1
    assert_select "#{form} a#copy-instance-link" \
                  "[data-controller='confirm-action']" \
                  "[data-action='confirm-action#reveal']" \
                  "[data-enter-to-confirm-target='reveal']" \
                  "[data-show-this-id='confirm-or-cancel-copy-instance-link-container']" \
                  "[data-must-have-value='instance_reference_id']", count: 1
    assert_select "#{form} div#confirm-or-cancel-copy-instance-link-container.hidden" \
                  "[data-enter-to-confirm-target='container']", count: 1
    assert_select "#{form} input#create-copy-of-instance" \
                  "[type='submit'][data-enter-to-confirm-target='confirm']", count: 1
  end
end
