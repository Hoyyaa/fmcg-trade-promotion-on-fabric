# Cột của các bảng Gold

Có 9 dim, 4 fact và 1 bridge, đã build đủ. Tên cột nguồn lấy từ các model staging trên nhánh main ngày 31/12. Khóa dùng luôn khóa tự nhiên của nguồn, không tạo surrogate key, trừ `coupon_key` (ghép `coupon_upc` và `campaign_id`). Cột kỹ thuật `_loaded_at` không đưa lên Gold.

## Fact

### fct\_sales: một dòng là một sản phẩm trong một giỏ hàng

| Cột | Ý nghĩa |
| --- | --- |
| `basket_id` | Mã giỏ hàng, một lần mua. Khóa cùng `product_id` |
| `product_id` | Sản phẩm, nối `dim_product` |
| `household_key` | Hộ mua, nối `dim_household` |
| `store_id` | Cửa hàng, nối `dim_store` |
| `day_no` | Số ngày trong nguồn (1-711), nối `dim_date` |
| `week_no` | Số tuần trong nguồn (1-102), nối `dim_week` |
| `trans_time` | Giờ mua dạng HHMM |
| `quantity` | Số lượng mua. Với xăng dầu không phải số món |
| `sales_value` | Tiền nhà bán lẻ thu về (USD) |
| `retail_disc` | Giảm giá thẻ thành viên, số âm |
| `coupon_disc` | Coupon của nhà sản xuất, số âm hoặc 0 |
| `coupon_match_disc` | Cửa hàng giảm thêm theo coupon, số âm hoặc 0 |
| `promo_status` | `promo`, `no_promo` hoặc `unknown` (cửa hàng, tuần không có dữ liệu khuyến mãi) |
| `display_code` | Vị trí trưng bày. `0` không trưng bày, `M` nhiều vị trí, NULL khi `unknown`. Nối `dim_display` |
| `mailer_code` | Vị trí trên tờ quảng cáo, quy ước như trên. Nối `dim_mailer` |
| `has_display` | 1 nếu có trưng bày, NULL khi `unknown` |
| `has_mailer` | 1 nếu có trên tờ quảng cáo, NULL khi `unknown` |
| `is_zero_quantity` | 1 nếu số lượng bằng 0 (DQ-04) |
| `is_zero_sales` | 1 nếu doanh số bằng 0 mà số lượng khác 0 (DQ-05) |
| `is_positive_retail_disc` | 1 nếu giảm giá thẻ thành viên là số dương (DQ-06) |

### fct\_promo\_uplift: một dòng là một sản phẩm, một cửa hàng, một tuần có khuyến mãi

| Cột | Ý nghĩa |
| --- | --- |
| `product_id`, `store_id`, `week_no` | Khóa của dòng |
| `display_code`, `mailer_code` | Vị trí trưng bày và vị trí trên tờ quảng cáo |
| `has_display`, `has_mailer` | Cờ để so chỉ trưng bày, chỉ quảng cáo, hoặc cả hai |
| `sales_value` | Doanh số tuần khuyến mãi, 0 nếu không bán được |
| `quantity` | Số lượng bán trong tuần, 0 nếu không bán được |
| `retail_disc`, `coupon_disc`, `coupon_match_disc` | Tổng từng loại giảm giá trong tuần |
| `regular_sales_value` | Doanh số theo giá gốc = `sales_value - retail_disc - coupon_match_disc`. Mẫu số của % giảm giá |
| `baseline_sales_value` | Doanh số bình thường ước tính mỗi tuần, từ các tuần không khuyến mãi trong 8 tuần trước |
| `baseline_quantity` | Như trên, tính theo số lượng |
| `non_promo_week_count` | Số tuần dùng để tính baseline |
| `baseline_status` | `ok` hoặc `not_enough_data` (dưới 4 tuần, baseline để NULL) |
| `incremental_sales_value` | `sales_value - baseline_sales_value` |
| `incremental_quantity` | `quantity - baseline_quantity` |
| `incremental_margin_value` | `incremental_sales_value * margin_pct` (giả định), NULL khi `not_enough_data` |
| `promo_cost_value` | `sales_value * promo_cost_pct` (giả định), NULL khi `not_enough_data` |
| `is_new_product` | 1 nếu sản phẩm mới bán lần đầu trong 8 tuần đó, baseline dễ thấp giả |
| `is_uplift_scope` | 1 nếu tuần 17-101 và không phải xăng dầu |

Uplift %, % giảm giá và ROI không lưu thành cột, Power BI tính từ tổng. ROI = (tổng `incremental_margin_value` - tổng `promo_cost_value`) / tổng `promo_cost_value`.

### fct\_campaign\_households: một dòng là một hộ được nhận một campaign

| Cột | Ý nghĩa |
| --- | --- |
| `household_key` | Hộ nhận campaign |
| `campaign_id` | Campaign, nối `dim_campaign` |
| `redemption_count` | Số lần hộ dùng coupon của campaign này, 0 nếu không dùng |
| `has_redeemed` | 1 nếu có dùng ít nhất một lần |
| `first_redemption_day` | Ngày dùng đầu tiên, NULL nếu không dùng |

### fct\_coupon\_redemptions: một dòng là một lần dùng coupon

| Cột | Ý nghĩa |
| --- | --- |
| `household_key` | Hộ dùng coupon |
| `campaign_id` | Campaign phát coupon |
| `coupon_upc` | Mã coupon. Một mã có thể thuộc nhiều campaign |
| `redemption_day`, `redemption_date` | Ngày dùng, dạng số ngày và ngày lịch |
| `bought_again` | 1 nếu trong 56 ngày tính từ hôm sau, hộ mua bất kỳ sản phẩm nào của coupon, 0 nếu không, NULL nếu chưa đủ 56 ngày dữ liệu phía sau |
| `coupon_key` | Ghép `coupon_upc` và `campaign_id`, nối `dim_coupon` |

## Dimension

### dim\_date: một dòng là một ngày

| Cột | Ý nghĩa |
| --- | --- |
| `day_no` | Số ngày trong nguồn, khóa |
| `sale_date` | Ngày lịch, tính từ `day_1_date` |
| `week_no` | Tuần trong nguồn |
| `month_start_date` | Ngày đầu tháng, để gom theo tháng |
| `week_start_date` | Ngày đầu tuần của ngày đó |

### dim\_week: một dòng là một tuần (bảng mới so với thiết kế)

`fct_promo_uplift` theo tuần, nếu nối vào `dim_date` theo `week_no` thì Power BI bị quan hệ nhiều-nhiều.

| Cột | Ý nghĩa |
| --- | --- |
| `week_no` | Số tuần, khóa |
| `week_start_date`, `week_end_date` | Ngày đầu và cuối tuần |
| `month_start_date` | Tháng của ngày đầu tuần |
| `is_uplift_week` | 1 nếu là tuần 17-101 |

### dim\_product: một dòng là một sản phẩm

| Cột | Ý nghĩa |
| --- | --- |
| `product_id` | Khóa |
| `manufacturer` | Mã nhà sản xuất, không có tên thật |
| `department` | Ngành hàng lớn, trống thì ghi `Unknown` |
| `commodity_desc` | Nhóm hàng, trống thì ghi `Unknown` |
| `sub_commodity_desc` | Nhóm hàng con, trống thì ghi `Unknown` |
| `brand` | `National` hoặc `Private` |
| `curr_size_of_product` | Quy cách, ví dụ trọng lượng |
| `is_fuel` | 1 nếu `sub_commodity_desc` = `GASOLINE-REG UNLEADED` |

### dim\_store: một dòng là một cửa hàng

| Cột | Ý nghĩa |
| --- | --- |
| `store_id` | Khóa |
| `has_promotion_data` | 1 nếu cửa hàng có dữ liệu khuyến mãi ít nhất một tuần |
| `promotion_week_count` | Số tuần có dữ liệu khuyến mãi |
| `first_week_no`, `last_week_no` | Tuần đầu và cuối cửa hàng xuất hiện |

### dim\_household: một dòng là một hộ (đủ 2.500 hộ)

| Cột | Ý nghĩa |
| --- | --- |
| `household_key` | Khóa |
| `age_desc` | Nhóm tuổi |
| `marital_status_code` | Tình trạng hôn nhân (mã) |
| `income_desc` | Khoảng thu nhập |
| `homeowner_desc` | Sở hữu nhà hay thuê |
| `hh_comp_desc` | Thành phần hộ, ví dụ có con hay không |
| `household_size_desc` | Số người trong hộ |
| `kid_category_desc` | Số con |
| `has_demographics` | 1 nếu hộ có thông tin, 0 thì các cột trên ghi `Unknown` |

### dim\_campaign: một dòng là một campaign

| Cột | Ý nghĩa |
| --- | --- |
| `campaign_id` | Khóa |
| `campaign_type` | TypeA, TypeB hoặc TypeC |
| `start_day`, `end_day` | Ngày bắt đầu, kết thúc theo số ngày nguồn |
| `start_date`, `end_date` | Ngày lịch tương ứng |

### dim_coupon: một dòng là một coupon trong một campaign

| Cột | Ý nghĩa |
| --- | --- |
| `coupon_key` | Ghép `coupon_upc` và `campaign_id`, khóa |
| `coupon_upc` | Mã coupon |
| `campaign_id` | Campaign phát coupon |

### dim\_display và dim\_mailer: một dòng là một mã (từ dbt seed)

| Cột | Ý nghĩa |
| --- | --- |
| `display_code` hoặc `mailer_code` | Mã trong nguồn, khóa, có thêm dòng `M` |
| `display_name` hoặc `mailer_name` | Nghĩa của mã, ví dụ `D` của mailer là trang đầu |

## Bridge

### bridge\_coupon\_product: một dòng là coupon + sản phẩm + campaign

| Cột | Ý nghĩa |
| --- | --- |
| `coupon_upc` | Mã coupon |
| `product_id` | Sản phẩm coupon áp dụng được |
| `campaign_id` | Campaign phát coupon |
| `coupon_key` | Nối `dim_coupon` |

## Seed cho ROI

`promo_assumptions`, một dòng là một ngành hàng (44 dòng, gồm `Unknown`). Giá trị là giả định, không phải số thật: hiện mọi ngành hàng dùng chung margin 25% và chi phí 5%. Nối qua `dim_product.department`.

| Cột | Ý nghĩa |
| --- | --- |
| `department` | Ngành hàng, khóa |
| `margin_pct` | Tỷ lệ lãi gộp giả định |
| `promo_cost_pct` | Chi phí khuyến mãi giả định, tính theo % doanh số |
