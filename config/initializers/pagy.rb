require "pagy/toolbox/paginators/method"

# A page number past the last page raises Pagy::RangeError instead of returning an empty page,
# which every list would show as "nothing here yet". ApplicationController redirects to the last page.
Pagy::OPTIONS[:raise_range_error] = true
