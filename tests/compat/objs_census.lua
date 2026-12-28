-- Every kind of object of the newest original (1.3.8-20261225) with its methods and metamethods, from the lists of its registry (28 Dec 2026, docs/ORIGINAL-20261225.md, "Phương thức của mọi đối tượng"): names only.
-- Makes one object of each kind here and looks for each name. Runs in the PC tests and, the same file, as a script on the phone, where most kinds exist: it prints the kinds and ends with OBJECTS OK or an error.
-- Connects a virtual keyboard, mouse and gamepad on the PC only; shows, taps and sends nothing.
local ON_PHONE = (function() local f = io.open('/System/Library/CoreServices/SystemVersion.plist', 'rb') if f then f:close() end return f ~= nil end)()
local DIR = ON_PHONE and XXT_HOME_PATH .. '/' or ''
-- Left out on purpose. cv.mat, matrix_dict_object: their finalizers would free memory that other handles use, so a script does not get them. cffi: debug.getmetatable gives a copy without the two.
local KNOWN = { ['cv.mat'] = '__gc', matrix_dict_object = '__gc', cffi_cdata_handle = '__gc __metatable', cffi_lib_handle = '__gc __metatable' }
local E = {
[':sqlite3'] = '__gc __index __name __tostring busy_handler busy_timeout changes close close_vm commit_hook create_aggregate create_collation create_function db_filename errcode errmsg error_code error_message exec execute get_ptr interrupt isopen last_insert_rowid load_extension nrows prepare progress_handler rollback_hook rows total_changes trace update_hook urows',
[':sqlite3:bu'] = '__gc __index __name finish pagecount remaining step',
[':sqlite3:ctx'] = '__index __name __tostring aggregate_count get_aggregate_data result result_blob result_double result_error result_int result_null result_number result_text set_aggregate_data user_data',
[':sqlite3:vm'] = '__gc __index __name __tostring bind bind_blob bind_names bind_parameter_count bind_parameter_name bind_values columns data finalize get_name get_named_types get_named_values get_names get_type get_types get_unames get_utypes get_uvalues get_value get_values idata inames isopen itypes last_insert_rowid nrows reset rows step type urows',
['DIR*'] = '__gc __index __name close files read rewind',
['FILE*'] = '__gc __index __name __tostring close flush getfd getpid lines read seek setnonblock setvbuf wclose write',
['SSL:Certificate'] = '__close __gc __index __name __tostring checkhost digest extensions getsignaturename issued issuer notafter notafter_t notbefore notbefore_t pem pubkey serial setencode subject validat',
['SSL:Connection'] = '__close __gc __index __name __tostring close dirty dohandshake exportkeyingmaterial getalpn getfd getfinished getlocalcertificate getlocalchain getpeercertificate getpeerchain getpeerfinished getpeerverification getsniname getstats info receive send setdane sethost sethostflags setstats settimeout settlsa sni want',
['SSL:Context'] = '__close __gc __index __name __tostring setverifyext',
['XXTJSCContextPtrMeta'] = '__gc __index __name __tostring check_syntax dofile dofile_async eval eval_async get global pointer preload pump pump_async release remote_inspection_enabled set set_json value',
['XXTJSValuePtrMeta'] = '__gc __index __name __tostring call call_as get invoke is_array is_boolean is_date is_null is_number is_object is_string is_undefined new pointer release set set_json to_bool to_boolean to_json to_number to_object to_string tobool toboolean tojson tonumber toobject tostring type',
['XXTNSPipePtrMeta'] = '__gc __index __name close get_rfd get_wfd rclose read wclose write',
['XXTNSTaskPtrMeta'] = '__gc __index __name args env exe_path getpid interrupt is_running kill launch pid qos release resume set_args set_env set_exe_path set_qos set_stderr set_stdin set_stdout set_work_dir stderr stdin stdout suspend terminate termination_reason termination_status wait_until_exit work_dir',
['XXTTask2PtrMeta'] = '__gc __index __name args env exe_path getpid gid interrupt is_running kill launch pgid pid qos release resume set_args set_env set_exe_path set_gid set_pgid set_qos set_stderr set_stdin set_stdout set_uid set_work_dir stderr stdin stdout suspend terminate termination_reason termination_status uid wait_until_exit work_dir',
['_LuaCFNotificationCenterCallbackHandle'] = '__gc __index __name release',
['_LuaCPDistributedMessagingCenterCallbackHandle'] = '__gc __index __name release',
['_LuaDispatchSourceCallback'] = '__gc __index __name get_data get_handle get_mask merge_data release resume suspend',
['_LuaEventState'] = '__gc __name',
['_LuaHIDEventCallbackHandle'] = '__gc __index __name release',
['_LuaOwnedBlock'] = '__gc __name',
['_XXT_CJSON_ARRAY_MT'] = '',
['alien buffer'] = '__gc __index __len __name __newindex __tostring',
['alien function'] = '__call __gc __index __name __tostring types',
['alien library'] = '__gc __index __name __tostring',
['app.xxtouch.ui_element.handle'] = '__gc __name',
['app.xxtouch.ui_element.observer'] = '__gc __index __name __tostring add close is_running last_error remove',
['app.xxtouch.ui_element.snapshot'] = '__index __name clear_text click decrease find find_all increase input_text scroll set_checked set_text set_value toggle',
['apple_ocr_request_object'] = '__gc __index __name destroy is is_done results',
['archive{entry}'] = '__gc __index __name atime birthtime ctime dev fflags gid gname hardlink ino mode mtime nlink pathname rdev size sourcepath symlink uid uname',
['archive{read}'] = '__gc __index __name close data headers next_header',
['archive{registry}'] = '<mt> __mode __name',
['archive{write}'] = '__gc __index __name close data header',
['async_alert{object}'] = '__gc __index __name __tostring dismiss results',
['async_http_request_object'] = '__gc __index __name cancel is_completion is_response_ready progress read_chunk response_head results',
['cffi_cdata_handle'] = '__add __band __bnot __bor __bxor __call __concat __div __eq __ffi_metatypes __gc __idiv __index __le __len __lt __metatable __mod __mul __name __newindex __pairs __pow __shl __shr __sub __tostring __unm',
['cffi_lib_handle'] = '__gc __index __metatable __name __newindex __tostring',
['colorcall{class}'] = '__call __index __name',
['color{method}'] = '__add __band __bnot __bor __bxor __call __div __eq __idiv __index __len __mul __name __newindex __pow __shl __shr __sub __tostring __unm',
['coreml.decoder'] = '__gc __index __name __tostring decode schema task',
['coreml.tracker'] = '__gc __index __name __tostring close reset state update',
['coreml_model_request_object'] = '__gc __index __name __tostring class_labels close compute_units input_count input_features input_info input_names is_done is_model_request is_session metadata output_count output_features output_info output_names predict predict_batch results run run_batch uses_cpu_only',
['coreml_multi_array_object'] = '__gc __index __name __tostring add argmax astype clamp clip_boxes clip_keypoints clone count data_type div dot exp flatten gather is_text_tokenizer l2_norm matmul max mean min mul normalize reshape reshape_keypoints scale scale_points select shape sigmoid slice softmax sort squeeze strides sub sum take to_cv_mat to_table topk transpose unsqueeze xywh_to_xyxy xyxy_to_xywh',
['coreml_text_tokenizer_object'] = '__gc __index __name __tostring context_length decode decode_batch encode encode_batch vocab_size',
['coreml_vision_request_object'] = '__gc __index __name __tostring class_labels close compute_units image_crop_and_scale_option input_count input_features input_info input_names is_done is_vision_request metadata output_count output_features output_info output_names predict results run uses_cpu_only',
['cv.mat'] = '__gc __index __name __tostring absdiff adaptive_threshold add add_weighted astype bilateral_filter bitwise_and bitwise_not bitwise_or bitwise_xor blur bytes calc_hist canny cart_to_polar channels circle clahe clone compare compare_hist connected_components_with_stats convert_scale_abs copy_make_border copy_to count_non_zero cvt_color depth dilate distance_transform divide draw_contours equalize_hist erode extract_channel fill_poly find_contours find_non_zero flip flood_fill gaussian_blur get get_rect_sub_pix good_features_to_track hough_circles hough_lines_p hu_moments in_range insert_channel laplacian line magnitude match_template mean mean_std_dev median_blur min_max_loc moments morphology_ex multiply norm normalize phase phase_correlate polar_to_cart polylines put_text pyr_down pyr_up rectangle reduce remap repeat reshape resize roi rotate scharr set set_to shape size sobel split subtract sum threshold to_image transpose type warp_affine warp_perspective',
['cv.vision.background'] = '__gc __index __name apply get_background_image release',
['cv.vision.capture'] = '__gc __index __name get read release set',
['cv.vision.cascade'] = '__gc __index __name detect_multi_scale release',
['cv.vision.detector'] = '__gc __index __name detect release',
['cv.vision.feature'] = '__gc __index __name compute detect detect_and_compute release',
['cv.vision.hog'] = '__gc __index __name compute detect_multi_scale release',
['cv.vision.matcher'] = '__gc __index __name knn_match match release',
['cv.vision.qr'] = '__gc __index __name decode detect detect_and_decode release',
['cv.vision.writer'] = '__gc __index __name release write',
['detect_rectangles_request_object'] = '__gc __index __name destroy is is_done results',
['directory metatable'] = '__gc __index __name close next',
['ev{async}'] = '__index __name __newindex callback clear_pending is_active is_pending is_watcher__ priority send start stop',
['ev{child}'] = '__index __name __newindex callback clear_pending getpid getrpid getstatus is_active is_pending is_watcher__ priority start stop',
['ev{idle}'] = '__index __name __newindex callback clear_pending is_active is_pending is_watcher__ priority start stop',
['ev{io}'] = '__index __name __newindex callback clear_pending getfd is_active is_pending is_watcher__ priority start stop',
['ev{loop}'] = '__gc __index __name backend count depth fork is_default iteration loop now unloop update_now',
['ev{signal}'] = '__index __name __newindex callback clear_pending is_active is_pending is_watcher__ priority start stop',
['ev{stat}'] = '__index __name __newindex callback clear_pending getdata is_active is_pending is_watcher__ priority start stop',
['ev{timer}'] = '__index __name __newindex again callback clear_pending is_active is_pending is_watcher__ priority start stop',
['iconv_t'] = '__gc __index __name',
['image_object'] = '__gc __index __name __tostring apple_ocr apple_register_translation binarization binarize binaryzation color_of_point copy crop cv_binarization cv_binarization_copy cv_binarize cv_binarize_copy cv_binaryzation cv_binaryzation_copy cv_compare_image cv_detect_templates cv_find_image cv_find_image_old cv_find_polygon cv_find_shapes cv_resize cv_resize_copy cv_to_mat cv_to_shapes destroy detect_rectangles dm_find_str dm_ocr draw_image find_color find_image get_color height is_color is_colors is_destroyed jpeg_data new_cgimage new_uiimage ocr_text paddle_ocr png_data qr_decode qr_scan replace_color resize resize_copy save_to_album save_to_album_safe save_to_jpeg_file save_to_png_file set_color size tess_ocr to_matrix turn_left turn_right turn_upondown turn_upsidedown width',
['lock metatable'] = '__gc __index __name free',
['lpeg-pattern'] = '__add __div __gc __index __len __mod __mul __name __pow __sub __unm',
['lpeglabel-pattern'] = '__add __div __gc __index __len __mul __name __pow __sub __unm',
['lyaml.parser'] = '__gc __name',
['lyaml.scanner'] = '__gc __name',
['lz.deflate.meta'] = '__gc __name',
['lz.inflate.meta'] = '__gc __name',
['matrix_dict_object'] = '__gc __index __name add_with_dict add_with_file add_with_string copy dump remove size',
['ncnn.decoder'] = '__gc __index __name __tostring decode is_released release schema task',
['ncnn.extractor'] = '__gc __index __name __tostring close extract input is_closed is_released release',
['ncnn.mat'] = '__gc __index __name __tostring add argmax bytes clamp clone copy_from_bytes dims div dot exp fill flatten gather get is_released matmul max mean min mul normalize rank release reshape select set shape sigmoid size slice softmax sort squeeze sub sum to to_table topk transpose type unsqueeze',
['ncnn.net'] = '__gc __index __name __tostring close create_extractor is_closed is_released release run',
['onnxruntime.custom_op_library'] = '__gc __index __name __tostring is_released release',
['onnxruntime.decoder'] = '__gc __index __name __tostring decode is_released release schema task',
['onnxruntime.io_binding'] = '__gc __index __name __tostring bind_input bind_output clear_inputs clear_outputs get_outputs is_released release synchronize_inputs synchronize_outputs',
['onnxruntime.map'] = '__gc __index __name __tostring get has_value is_released keys pairs release set type',
['onnxruntime.run_options'] = '__gc __index __name __tostring is_released log_severity_level log_verbosity_level release reset_terminate tag terminate',
['onnxruntime.sequence'] = '__gc __index __name __tostring get has_value is_released items length release type',
['onnxruntime.session'] = '__gc __index __name __tostring close create_io_binding end_profiling input_count input_info input_names is_closed is_released memory_info_for_inputs memory_info_for_outputs metadata output_count output_info output_names overridable_initializer_count overridable_initializer_info overridable_initializer_names profiling_start_time_ns register_custom_op_library release run run_into run_with_iobinding set_ep_dynamic_options',
['onnxruntime.sparse_tensor'] = '__gc __index __name __tostring dense_shape format get has_value indices is_released release to_dense type values',
['onnxruntime.tensor'] = '__gc __index __name __tostring add argmax bytes clamp clone copy_from_bytes div dot exp fill flatten gather get is_released matmul max mean min mul normalize rank release reshape select set shape sigmoid size slice softmax sort squeeze sub sum to to_cv_mat to_table topk transpose type unsqueeze',
['onnxruntime.tracker'] = '__gc __index __name __tostring close is_closed is_released release reset state update',
['onnxruntime.value'] = '__gc __index __name __tostring get has_value is_released release type',
['openssl.asn1_integer'] = '__eq __gc __index __len __name __tostring adj bn check class d2i data diff dup get i2d length set toprint tostring toutf8 type',
['openssl.asn1_object'] = '__eq __gc __index __name __tostring class d2i data dup equals i2d ln name nid sn txt',
['openssl.asn1_string'] = '__eq __gc __index __len __name __tostring adj bn check class d2i data diff dup get i2d length set toprint tostring toutf8 type',
['openssl.asn1_time'] = '__eq __gc __index __len __name __tostring adj bn check class d2i data diff dup get i2d length set toprint tostring toutf8 type',
['openssl.asn1_type'] = '__eq __gc __index __name __tostring asn1string class cmp i2d info octet type',
['openssl.bio'] = '__gc __index __name __tostring accept cipher_status class close connect destroy_pair fd flush free get_md get_mem gets handshake nbio next pending pop push puts read reset retry seek shutdown ssl tell type write',
['openssl.bn'] = '__add __div __eq __gc __index __lt __mod __mul __name __pow __sub __tostring __unm abs add addmod aprime bits compare div divmod gcd invmod isneg isodd isone isprime iszero mod mul mulmod neg number pow powmod random rmod sqr sqrmod sqrtmod sub submod text tohex tonumber tostring totext version',
['openssl.cms'] = '__gc __index __name __tostring add_receipt add_signers class content data detached digest_verify export final get_signers sign_receipt type verify_receipt',
['openssl.dh'] = '__gc __index __name __tostring check class generate_key parse',
['openssl.dsa'] = '__gc __index __name __tostring class parse set_engine',
['openssl.ec_group'] = '__eq __gc __index __name __tostring affine_coordinates asn1_flag bn2point class cofactor curve curve_name degree dup equal generate_key generator hex2point is_at_infinity is_on_curve oct2point order parse point2bn point2hex point2oct point_add point_conversion_form point_dbl point_dup point_equal point_invert point_mul point_new seed set_to_infinity',
['openssl.ec_key'] = '__gc __index __name __tostring check class compute_key conv_form do_sign do_verify enc_flags export group parse set_method sign verify',
['openssl.ec_point'] = '__gc __index __name __tostring class copy',
['openssl.evp_cipher'] = 'BytesToKey __index __name __tostring cipher class decrypt decrypt_new encrypt encrypt_new info new',
['openssl.evp_cipher_ctx'] = '__gc __index __name __tostring class close ctrl final info init padding update',
['openssl.evp_digest'] = '__index __name __tostring class digest info new signInit verifyInit',
['openssl.evp_digest_ctx'] = '__gc __index __name __tostring class close data final info reset sign signFinal signUpdate update verify verifyFinal verifyUpdate',
['openssl.evp_pkey'] = '__gc __index __name __tostring as_sm2 bits class ctx decrypt derive encrypt export get_public is_private missing_paramaters open parse seal sign verify',
['openssl.evp_pkey_ctx'] = '__gc __index __name __tostring class ctrl decrypt decrypt_init encrypt encrypt_init keygen sign sign_init verify verify_init',
['openssl.hmac_ctx'] = '__gc __index __name __tostring class close final size update',
['openssl.lhash'] = '__gc __index __name __tostring class export get_number get_string parse',
['openssl.ocsp_basicresp'] = '__gc __index __name __tostring add add_ext class copy_nonce info response sign',
['openssl.ocsp_certid'] = '__gc __index __name __tostring class info',
['openssl.ocsp_onereq'] = '__index __name __tostring class',
['openssl.ocsp_request'] = '__gc __index __name __tostring add add_ext class export is_signed parse sign',
['openssl.ocsp_response'] = '__gc __index __name __tostring class export parse',
['openssl.ocsp_singleresp'] = '__gc __index __name __tostring add_ext class info',
['openssl.pkcs7'] = '__gc __index __name __tostring add class decrypt export final parse set_content set_digest type verify',
['openssl.rsa'] = '__gc __index __name __tostring class decrypt encrypt export isprivate parse set_engine sign size verify',
['openssl.srp_gn'] = '__index __name __tostring calc_a calc_b calc_client_key calc_server_key calc_u calc_x class create_verifier',
['openssl.ssl'] = '__gc __index __name __tostring accept cache_hit class clear connect ctx current_cipher current_compression dup get get_alpn_selected getfd getpeerverification handshake is_server peek peer pending read renegotiate renegotiate_abbreviated renegotiate_pending session session_reused set set_accept_state set_connect_state shutdown use want write',
['openssl.ssl_ctx'] = '__gc __index __name __tostring add bio cert_store class flush_sessions mode num_tickets options quiet_shutdown session session_cache_mode set_alpn_protos set_alpn_select_cb set_cert_verify set_servername_callback set_session_callback ssl timeout use verify_depth verify_locations verify_mode version',
['openssl.ssl_session'] = '__gc __index __name __tostring class compress_id export has_ticket id is_resumable peer time timeout',
['openssl.ts_accuracy'] = '__gc __index __name __tostring class dup export micros millis seconds totable',
['openssl.ts_msg_imprint'] = '__gc __index __name __tostring algo class dup export msg totable',
['openssl.ts_req'] = '__gc __index __name __tostring add_ext cert_req class dup export info msg_imprint nonce policy_id to_verify_ctx version',
['openssl.ts_resp'] = '__gc __index __name __tostring class dup export status_info token tst_info',
['openssl.ts_resp_ctx'] = '__gc __index __name __tostring accuracy add_flags certs class clock_precision_digits create_response default_policy md policies request set_serial_cb set_time_cb sign signer tst_info',
['openssl.ts_tst_info'] = '__gc __index __name __tostring accuracy class extensions msg_imprint nonce ordering policy_id serial time tsa version',
['openssl.ts_verify_ctx'] = '__gc __index __name __tostring class data flags imprint store verify',
['openssl.x509'] = '__eq __gc __index __name __tostring check check_email check_host check_ip_asc class digest equal export extensions issuer notafter notbefore parse pubkey serial sign subject validat verify version',
['openssl.x509_algor'] = '__eq __gc __index __name __tostring class dup equals get md set tostring',
['openssl.x509_attribute'] = '__gc __index __name __tostring class data dup info object type',
['openssl.x509_crl'] = '__eq __gc __index __len __name __tostring add class cmp count diff digest export extensions get issuer lastUpdate nextUpdate parse sign sort updateTime verify version',
['openssl.x509_extension'] = '__gc __index __name __tostring class critical data dup export info object',
['openssl.x509_name'] = '__eq __gc __index __len __name __tostring add_entry class cmp delete_entry digest dup entry_count get_entry get_text hash i2d info oneline toprint tostring',
['openssl.x509_req'] = '__gc __index __name __tostring attr_count attribute check class digest dup export extensions parse public sign subject to_x509 verify version',
['openssl.x509_revoked'] = '__gc __index __name __tostring class extensions info reason revocationDate serialNumber',
['openssl.x509_store'] = '__gc __index __name __tostring add add_lookup class depth flags load purpose trust',
['paddle_ocr_context'] = '__gc __index __name __tostring destroy predict',
['paddle_yolov3_object_detector'] = '__gc __index __name __tostring destroy predict',
['poscall{class}'] = '__call __index __name',
['posix_spawn_file_actions_t'] = '__gc __index __name addclose adddup2 addopen',
['posix_spawnattr_t'] = '__gc __index __name getflags getpgroup getsigdefault getsigmask setflags setpgroup setsigdefault setsigmask',
['pos{method}'] = '__add __concat __index __len __lt __mod __name __newindex __pow __tostring',
['proxy_session_object'] = '__gc __index __name __tostring cookies_for_url copy copy_stream delete delete_cookies_for_url delete_stream form_urlencoded_to_table get get_stream head head_stream lock lock_stream mkcol mkcol_stream move move_stream options options_stream patch patch_stream post post_stream propfind propfind_stream proppatch proppatch_stream put put_stream request request_stream table_to_form_urlencoded trace trace_stream unlock unlock_stream',
['regex_t'] = '__gc __index __name __tostring',
['serial{client}'] = '__gc __index __name __tostring class close dirty getfd getstats receive send serial{any} setfd setstats settimeout',
['sighandler_t*'] = '__eq __index __name',
['sigset_t'] = '__index __name',
['simulated_location.session'] = '__gc __index __name append append_route close playback reset set start stop',
['struct addrinfo*'] = '__gc __index __name',
['struct ifaddrs*'] = '__gc __index __name',
['struct sockaddr'] = '__index __name __tostring',
['tcp{client}'] = '__gc __index __name __tostring accept bind class close connect dirty getfamily getfd getoption getpeername getsockname getstats gettimeout listen receive send setfd setoption setpeername setsockname setstats settimeout shutdown tcp{any}',
['tcp{master}'] = '__gc __index __name __tostring accept bind class close connect dirty getfamily getfd getoption getpeername getsockname getstats gettimeout listen receive send setfd setoption setpeername setsockname setstats settimeout shutdown tcp{any}',
['tcp{server}'] = '__gc __index __name __tostring accept bind class close connect dirty getfamily getfd getoption getpeername getsockname getstats gettimeout listen receive send setfd setoption setpeername setsockname setstats settimeout shutdown tcp{any}',
['udp{connected}'] = '__gc __index __name __tostring class close dirty getfamily getfd getoption getpeername getsockname gettimeout receive receivefrom select{able} send sendto setfd setoption setpeername setsockname settimeout udp{any}',
['udp{unconnected}'] = '__gc __index __name __tostring class close dirty getfamily getfd getoption getpeername getsockname gettimeout receive receivefrom select{able} send sendto setfd setoption setpeername setsockname settimeout udp{any}',
['uimatcher'] = '__gc __index __len __name __tostring destroy is_destroyed match',
['unixdgram{connected}'] = '__gc __index __name __tostring bind class close connect dirty getfd getsockname gettimeout receive receivefrom select{able} send sendto setfd setoption setpeername setsockname settimeout unixdgram{any}',
['unixdgram{unconnected}'] = '__gc __index __name __tostring bind class close connect dirty getfd getsockname gettimeout receive receivefrom select{able} send sendto setfd setoption setpeername setsockname settimeout unixdgram{any}',
['unixstream{client}'] = '__gc __index __name __tostring accept bind class close connect dirty getfd getsockname getstats listen receive send setfd setoption setpeername setsockname setstats settimeout shutdown unixstream{any}',
['unixstream{master}'] = '__gc __index __name __tostring accept bind class close connect dirty getfd getsockname getstats listen receive send setfd setoption setpeername setsockname setstats settimeout shutdown unixstream{any}',
['unixstream{server}'] = '__gc __index __name __tostring accept bind class close connect dirty getfd getsockname getstats listen receive send setfd setoption setpeername setsockname setstats settimeout shutdown unixstream{any}',
['xxtouch.hardware_gamepad'] = '__gc __index __name __tostring disconnect down get_properties is_connected reset set_dpad set_stick up',
['xxtouch.hardware_keyboard'] = '__gc __index __name __tostring disconnect down get_properties is_connected up',
['xxtouch.hardware_mouse'] = '__gc __index __name __tostring disconnect down get_properties is_connected move scroll up',
['zip{archive.file}'] = '__gc __index __name close read',
['zip{archive}'] = '__name add add_dir close delete get_archive_comment get_external_attributes get_file_comment get_name get_num_files name_locate open rename replace set_archive_comment set_file_comment stat',
['zip{weak}'] = '__index __mode __name',
}
do local f = io.open(DIR .. 'cb_vocab.txt', 'w') f:write('a\nb\n[UNK]\n') f:close() end local gm = debug.getmetatable
local done, why, bad, count = {}, {}, {}, 0
local function report(kind, miss) count = count + 1 local left = {} for _, n in ipairs(miss) do if not (KNOWN[kind] or ''):find(n, 1, true) then left[#left + 1] = n end end if left[1] then bad[#bad + 1] = kind .. ': ' .. table.concat(left, ' ') end end
local function chk(kind, mk, ...)
  local want = E[kind] if not want then error('unknown kind ' .. kind) end
  local t = table.pack(pcall(mk, ...)) local ok, o = t[1], t[2]
  if not ok or o == nil or o == false or (type(o) ~= 'userdata' and type(o) ~= 'table') then why[kind] = tostring(o):sub(1, 80) return end
  local mt = gm(o) local miss = {}
  for n in want:gmatch('%S+') do local v
    if n:sub(1, 2) == '__' then v = type(mt) == 'table' and rawget(mt, n) if v == nil or v == false then v = select(2, pcall(function() return o[n] end)) if type(v) == 'string' and v:find('index') then v = nil end end
    else local ok2, x = pcall(function() return o[n] end) v = ok2 and x or nil end
    if v == nil or v == false then miss[#miss + 1] = n end end
  done[kind] = true
  local name = type(mt) == 'table' and rawget(mt, '__name')
  report(kind, miss) if ON_PHONE then print(#miss == 0 and 'OK' or 'MISS', kind, type(o), #miss == 0 and '' or table.concat(miss, ' '), name ~= kind and 'name=' .. tostring(name) or '') end return o
end
local function safe(n) local ok, m = pcall(require, n) if not ok then return setmetatable({}, { __index = function() return function() error('no module ' .. n) end end }) end return m end
local sq = safe 'lsqlite3'
local db = chk(':sqlite3', sq.open_memory)
if db then pcall(function() db:exec('create table t(a)') db:exec('insert into t values(1)') end)
  chk(':sqlite3:vm', function() return db:prepare('select * from t') end) chk(':sqlite3:bu', function() return sq.backup_init(sq.open_memory(), 'main', db, 'main') end)
  local ctx db:create_function('ff', 1, function(c, v) chk(':sqlite3:ctx', function() return c end) c:result(1) end) pcall(function() for _ in db:rows('select ff(a) from t') do end end) end
local unix = safe 'unix'
chk('DIR*', function() return unix.opendir('.') end) chk('regex_t', function() return unix.regcomp('a') end) chk('FILE*', function() return io.stdout end) chk('sigset_t', function() return unix.sigemptyset and (unix.sigemptyset()) or unix.sigfillset() end)
chk('sighandler_t*', function() return unix.SIG_DFL or unix.SIG_IGN end)
chk('struct addrinfo*', function() local a, b, c = unix.getaddrinfo('127.0.0.1', '80') return type(b) == 'userdata' and b or a end)
local reg = debug.getregistry()
-- metatables read from the registry when no object can be made cheaply
local function regchk(k) local mt = reg[k] if type(mt) ~= 'table' then return end local miss = {} local ix = rawget(mt, '__index') for n in E[k]:gmatch('%S+') do if rawget(mt, n) == nil and not (type(ix) == 'table' and ix[n] ~= nil) then miss[#miss + 1] = n end end done[k] = true report(k, miss) end
for _, m in ipairs { 'unix', 'openssl', 'ssl', 'ssl.context', 'ssl.core', 'ssl.x509', 'socket', 'socket.unix', 'socket.serial', 'iconv', 'lpeg', 'lpeglabel', 'lyaml', 'zlib', 'archive', 'zip', 'brimworks.zip', 'spawn.posix', 'alien', 'ffi', 'simulated_location', 'jscore', 'ev', 'lfs' } do pcall(require, m) end
chk('lock metatable', function() lfs.mkdir(DIR .. 'cb_objs_lock') return lfs.lock_dir(DIR .. 'cb_objs_lock') end) pcall(function() os.remove(DIR .. 'cb_objs_lock/lockfile.lfs') lfs.rmdir(DIR .. 'cb_objs_lock') end)
chk('directory metatable', function() return select(2, lfs.dir('.')) end)
chk('XXTNSPipePtrMeta', function() return sys.task('/bin/ls'):stdout() end) chk('XXTTask2PtrMeta', function() return sys.task('/bin/ls') end) chk('XXTNSTaskPtrMeta', function() return sys.task0('/bin/ls', 'ls') end)
chk('_LuaCFNotificationCenterCallbackHandle', function() return notification_center_register_callback({ center = 'local', name = 'cb.objs' }, function() end) end)
chk('_LuaCPDistributedMessagingCenterCallbackHandle', function() return cpdistributed_messaging_center_register_callback('cb.objs', 'ask', function() end) end)
chk('_LuaDispatchSourceCallback', function() return dispatch_source_register_callback('timer', 100000, 100000, function() end) end)
chk('_LuaHIDEventCallbackHandle', function() return hid_event_register_callback(nil, function() end) end)
chk('app.xxtouch.ui_element.observer', function() return ui_element_builtin.observe(nil, function() end) end) chk('app.xxtouch.ui_element.snapshot', function() return ui_element_builtin.snapshot() end)
local img = image.new(40, 40) chk('image_object', function() return img end)
local shot if ON_PHONE then shot = screen.image(0, 0, 40, 40) else shot = img end
chk('apple_ocr_request_object', function() return img:apple_ocr { async = true } end) chk('detect_rectangles_request_object', function() return img:detect_rectangles { async = true } end)
chk('async_alert{object}', function() return async_alert.new('t', 'm') end)
local s = http.get_stream { url = 'http://127.0.0.1:9/', timeout = 1 } chk('async_http_request_object', function() return s.__req end) chk('proxy_session_object', http.new_proxy_session, {})
local ffi = safe 'ffi' chk('cffi_cdata_handle', function() return ffi.new('int') end) chk('cffi_lib_handle', function() return ffi.C end)
chk('colorcall{class}', function() return color end) chk('color{method}', function() return color(255) end) chk('poscall{class}', function() return pos end) chk('pos{method}', function() return pos(1, 2) end)
chk('coreml.decoder', function() return coreml.create_decoder { task = 'detect' } end) chk('coreml.tracker', function() return coreml.tracker() end) chk('coreml_multi_array_object', function() return coreml.multi_array_from_table({ 1, 2 }, { shape = { 2 }, data_type = 'float32' }) end)
chk('coreml_text_tokenizer_object', function() return coreml.new_whitespace_tokenizer { vocab_path = DIR .. 'cb_vocab.txt' } end) regchk 'coreml_model_request_object' regchk 'coreml_vision_request_object'
local cv = require 'image.cv' local vid = cv.videoio chk('cv.vision.writer', function() return vid.open_writer(DIR .. 'cb_objs.avi', 'MJPG', 5, 40, 40) end) chk('cv.vision.capture', function() return vid.open_file(DIR .. 'cb_objs.avi') end) os.remove(DIR .. 'cb_objs.avi')
chk('cv.mat', function() return img:cv_to_mat() end) chk('cv.vision.background', function() return cv.video.background_subtractor_mog2() end) chk('cv.vision.hog', function() return cv.objdetect.hog_descriptor() end)
chk('cv.vision.matcher', function() return cv.features2d.bf_matcher() end) chk('cv.vision.qr', function() return cv.objdetect.qr_code_detector() end) chk('cv.vision.feature', function() return cv.features2d.orb() end)
chk('cv.vision.detector', function() return cv.features2d.simple_blob_detector() end)
chk('cv.vision.cascade', function() return cv.objdetect.cascade_classifier('cb_none.xml') end)
chk('matrix_dict_object', function() return matrix_dict.new() end) chk('uimatcher', function() return screen.compile { { { 1, 1, 1 } } } end)
chk('paddle_ocr_context', function() return cv.paddle_ocr_init {} end) chk('paddle_yolov3_object_detector', function() return cv.new_paddle_yolov3 {} end)
local ev = safe 'ev' chk('ev{async}', function() return ev.Async.new(function() end) end) chk('ev{child}', function() return ev.Child.new(function() end, 99999, false) end) chk('ev{idle}', function() return ev.Idle.new(function() end) end) chk('ev{io}', function() return ev.IO.new(function() end, 0, ev.READ) end) chk('ev{loop}', function() return ev.Loop.new() end)
chk('ev{signal}', function() return ev.Signal.new(function() end, 30) end) chk('ev{stat}', function() return ev.Stat.new(function() end, '/') end) chk('ev{timer}', function() return ev.Timer.new(function() end, 1) end)
local ort = safe 'onnxruntime' chk('onnxruntime.tensor', function() return ort.tensor('float32', { 2 }, { 1, 2 }) end) chk('onnxruntime.run_options', function() return ort.run_options() end) chk('onnxruntime.tracker', function() return ort.tracker() end) chk('onnxruntime.decoder', function() return ort.create_decoder { task = 'detect' } end)
local ncnn = safe 'ncnn' chk('ncnn.mat', function() return ncnn.mat('float32', { 3 }, { 1, 2, 3 }) end) chk('ncnn.net', function() return ncnn.net { param_path = 'cb_n.param', model_path = 'cb_n.bin' } end) chk('ncnn.decoder', function() return ncnn.create_decoder { task = 'detect' } end) chk('ncnn.extractor', function() return ncnn.net { param_path = 'cb_n.param', model_path = 'cb_n.bin' }:create_extractor() end)
local js = safe 'jscore' local c = chk('XXTJSCContextPtrMeta', function() return js.context() end) chk('XXTJSValuePtrMeta', function() return c:eval('1+1') end)
local sp = safe 'spawn.posix' chk('posix_spawnattr_t', function() return sp.new_attr() end) chk('posix_spawn_file_actions_t', function() return sp.new_file_actions() end)
if not ON_PHONE then chk('xxtouch.hardware_gamepad', function() return gamepad.connect() end) chk('xxtouch.hardware_keyboard', function() return key.connect_keyboard() end) chk('xxtouch.hardware_mouse', function() return mouse.connect() end) end
local rest = {} for k in pairs(E) do if not done[k] and type(reg[k]) == 'table' then rest[#rest + 1] = k end end table.sort(rest) for _, k in ipairs(rest) do regchk(k) end
local no = {} for k in pairs(E) do if not done[k] then no[#no + 1] = k end end table.sort(no) for i, k in ipairs(no) do no[i] = k .. (why[k] and ' (' .. why[k] .. ')' or '') end
os.remove(DIR .. 'cb_vocab.txt')
-- Not a pass: the kinds this program could not give.
local t = ('objects: %d kinds checked, %d with something missing; %d not here: %s'):format(count, #bad, #no, table.concat(no, ', ')) if ON_PHONE then print(t) else sys.log('SKIPPED: ' .. t) end
if bad[1] then error('missing in objects: ' .. table.concat(bad, '; '), 0) end if ON_PHONE then print('OBJECTS OK') end
