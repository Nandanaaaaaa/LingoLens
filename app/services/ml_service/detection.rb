module MlService
  Detection = Data.define(
    :label,
    :confidence,
    :bbox_x,
    :bbox_y,
    :bbox_width,
    :bbox_height
  )
end
