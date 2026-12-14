module LessonsHelper
  BBOX_COLORS = %w[
    #ec4899
    #f59e0b
    #10b981
    #3b82f6
    #8b5cf6
    #ef4444
  ].freeze

  def bounding_box_color(index)
    BBOX_COLORS[index % BBOX_COLORS.length]
  end

  def bounding_box_style(detected_object, index)
    color = bounding_box_color(index)
    format(
      "left: %.2f%%; top: %.2f%%; width: %.2f%%; height: %.2f%%; --box-color: %s;",
      detected_object.bbox_x * 100,
      detected_object.bbox_y * 100,
      detected_object.bbox_width * 100,
      detected_object.bbox_height * 100,
      color
    )
  end
end
