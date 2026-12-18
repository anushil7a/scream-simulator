-- The listener follows the camera. Remove only the zoom beyond the usual
-- third-person view, preserving source bearing and the avatar range limit.
return function(camera,position,distance,range)
 if camera and distance and distance<=range then
  local eye=camera.CFrame.Position
  local extra=vector.magnitude(eye-camera.Focus.Position)-14
  if extra>0 then
   local offset=position-eye
   local depth=vector.magnitude(offset)
   local limit=math.max(14,distance,depth-extra)
   if depth>limit then return eye+offset*(limit/depth) end
  end
 end
 return position
end
