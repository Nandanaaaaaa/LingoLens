require "test_helper"

class DetectedObjectTest < ActiveSupport::TestCase
  test "valid detected object computes confidence percentage" do
    obj = DetectedObject.new(
      lesson: lessons(:one),
      label: "cup",
      confidence: 0.924,
      bbox_x: 0.1,
      bbox_y: 0.2,
      bbox_width: 0.3,
      bbox_height: 0.4
    )

    assert obj.valid?
    assert_equal 92.4, obj.confidence_percentage
  end

  test "rejects out-of-range confidence or bounding box coordinates" do
    obj = DetectedObject.new(
      lesson: lessons(:one),
      label: "cup",
      confidence: 1.5,
      bbox_x: -0.1,
      bbox_y: 0.2,
      bbox_width: 0.3,
      bbox_height: 0.4
    )

    assert_not obj.valid?
    assert obj.errors[:confidence].any?
    assert obj.errors[:bbox_x].any?
  end
end
