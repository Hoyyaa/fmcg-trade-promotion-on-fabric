# Dựng báo cáo Power BI khuyến mãi

File này để Claude Code đọc và làm theo. Giao diện mẫu: `docs/power-bi-demo.html`. Chỉ lấy bố cục, tên và loại biểu đồ, **số trong demo là số mẫu, không dùng**.

Measure và quan hệ đã có: xem `docs/power-bi-guide.md`. Chỗ nào hai file khác nhau thì theo file này.

## Quy tắc chung

- Workspace `fmcg-dev`, warehouse `wh_fmcg`, model `sm_fmcg_promotion` (Direct Lake).
- Model đã có 12 bảng, 17 quan hệ, 17 measure. Chỉ thêm, không xóa, không đổi tên, không sửa cái cũ.
- Không sửa báo cáo cũ. Tạo báo cáo mới `rpt_fmcg_promotion_v2`.
- Tải định nghĩa model và báo cáo cũ về `powerbi/backup/` trước khi sửa gì, và thêm thư mục này vào `.gitignore`. Bản đang làm để ở `powerbi/`. Repo public, nên không để token, email hay dữ liệu vào đó.
- Direct Lake hạn chế calculated column, nên cột mới làm ở dbt.
- Tỷ lệ luôn tính từ tổng, không lấy trung bình các dòng.
- **Toàn bộ chữ trên báo cáo là tiếng Anh.** Chỉ dùng visual có sẵn của Power BI.
- **Không đưa số nào dựa trên margin hay chi phí giả định lên báo cáo.** ROI cũ vẫn để trong model, không đặt lên trang.
- Không thêm ghi chú thừa. Công thức để trong phần mô tả của measure và tooltip.

## Phần 1: trang Overview, Uplift, Campaigns & coupons

Cần một cột mới ở dbt: `baseline_regular_sales_value` trong `int_promo_baseline` và `fct_promo_uplift`. Các cột khác để Phần 2.

### Measure mới

Chỉ tính các dòng có baseline, để `Promo sales = Baseline sales + Incremental sales`.

```dax
Promo sales =
CALCULATE (
    SUM ( fct_promo_uplift[sales_value] ),
    fct_promo_uplift[is_uplift_scope] = 1,
    fct_promo_uplift[baseline_status] = "ok"
)
```

```dax
Discount given =
CALCULATE (
    SUM ( fct_promo_uplift[regular_sales_value] ) - SUM ( fct_promo_uplift[sales_value] ),
    fct_promo_uplift[is_uplift_scope] = 1,
    fct_promo_uplift[baseline_status] = "ok"
)
```

```dax
Discount depth % = DIVIDE ( [Discount given], [Promo sales] + [Discount given] )
```

Tuần không khuyến mãi vẫn giảm giá khoảng 14%. Incremental sales đã trừ baseline, nên tiền giảm giá cũng phải trừ phần giảm của tuần bình thường.

```dax
Extra discount =
[Discount given]
    - CALCULATE (
        SUM ( fct_promo_uplift[baseline_regular_sales_value] ) - SUM ( fct_promo_uplift[baseline_sales_value] ),
        fct_promo_uplift[is_uplift_scope] = 1,
        fct_promo_uplift[baseline_status] = "ok"
    )
```

```dax
Return per $1 =
VAR extra = [Extra discount]
RETURN
    IF ( extra > 0, DIVIDE ( [Incremental sales], extra ) )
```

Để trống khi Extra discount từ 0 trở xuống. Mô tả của measure phải ghi: so với cách bán bình thường, không phải so với không giảm giá gì.

Ngưỡng là 50 USD cho mỗi tháng đang chọn, dùng chung cho Low return groups, Cut or rework, Repeat và scatter.

```dax
Min extra discount =
50 * CALCULATE ( DISTINCTCOUNT ( dim_week[month_start_date] ), dim_week[is_uplift_week] = 1 )
```

```dax
Return gap = [Incremental sales] - [Extra discount]
```

```dax
Low return groups =
VAR min_extra = [Min extra discount]
RETURN
    COUNTROWS (
        FILTER (
            SUMMARIZE ( fct_promo_uplift, dim_product[department], dim_product[commodity_desc] ),
            [Extra discount] >= min_extra && [Return per $1] < 1
        )
    ) + 0
```

So với cùng kỳ: lấy các tuần đang chọn, lùi 52 tuần. Chỉ hiện khi năm trước có đủ dữ liệu, vì uplift bắt đầu từ tuần 17.

```dax
Promo sales LY =
VAR w =
    SELECTCOLUMNS (
        CALCULATETABLE ( VALUES ( dim_week[week_no] ), dim_week[is_uplift_week] = 1 ),
        "@w", dim_week[week_no] - 52
    )
RETURN
    IF (
        MINX ( w, [@w] ) >= 17,
        CALCULATE ( [Promo sales], REMOVEFILTERS ( dim_week ), TREATAS ( w, dim_week[week_no] ) )
    )
```

Làm tương tự cho Incremental sales, Uplift %, Discount given, Discount depth %, Return per $1. Số tiền thì so bằng %, còn tỷ lệ thì so bằng điểm phần trăm.

Viết thêm measure chữ cho hai ô **Key takeaways** và **Needs attention**, đổi theo bộ lọc. Câu chữ theo demo, số lấy từ measure. Không viết cứng con số hay kết luận nào.

### Bố cục chung

Trang 16:9. Dải tiêu đề navy, nút chuyển trang, slicer bên trái, 6 thẻ KPI, ô nhận định, rồi tới biểu đồ. Baseline màu xám, incremental màu teal, phần xấu màu đỏ cam. Không dùng biểu đồ hai trục.

Slicer của trang Overview và Uplift:

- **Period:** `dim_week[month_start_date]`, mặc định 6 tháng gần nhất trong phạm vi tuần 17-101.
- **Department:** danh sách dọc, chọn nhiều, bật "Select all", có thanh cuộn.
- **Brand type:** `dim_product[brand]`.

### Trang 1: Overview

| Visual | Nội dung |
| --- | --- |
| 6 thẻ | Promo sales, Incremental sales, Uplift %, Discount given, Discount depth %, Return per $1, kèm so cùng kỳ |
| Hai ô chữ | Key takeaways, Needs attention |
| Cột chồng | Promo sales by month: Baseline sales và Incremental sales. Không theo slicer Period, vẫn theo Department và Brand type. Phụ đề: "All months, not affected by Period. May 25 and Dec 26 have 3 weeks". Tooltip có số tuần của tháng |
| Scatter | Mỗi chấm một `department`, X Discount depth %, Y Uplift %, Size Discount given. Chỉ lấy nhóm có cả Extra discount và Baseline sales từ ngưỡng trở lên. Màu theo Return per $1 cao hay thấp hơn mức chung, mức chung tính từ tổng. Không có đường trung bình |
| Bảng Cut or rework | `department`, `commodity_desc`, Discount given, Extra discount, Incremental sales, Uplift %, Return per $1. Lọc Return per $1 dưới 1 và Extra discount từ ngưỡng. Tối đa 10 dòng, Return gap thấp nhất lên đầu |
| Bảng Repeat | Cùng cột, lọc Return per $1 từ 2 và Extra discount từ ngưỡng. Tối đa 10 dòng, Return gap cao nhất lên đầu |

### Trang 2: Uplift

| Visual | Nội dung |
| --- | --- |
| Thẻ | Baseline sales, Incremental sales, Uplift %, Uplift units %, Baseline coverage % |
| Thanh ngang | Uplift by promotion type: both, display only, mailer only |
| Thanh ngang | Uplift by display location: top 5 `dim_display[display_name]`, bỏ nhóm không có display |
| Thanh ngang | Uplift by mailer position: top 5 `dim_mailer[mailer_name]`, bỏ nhóm không có mailer |
| Thanh ngang | Incremental sales by department, top 8 |

Display location và mailer position chỉ lấy nhóm có Baseline sales từ 500 trở lên.

### Trang 3: Campaigns & coupons

Slicer: `dim_campaign[campaign_type]`.

| Visual | Nội dung |
| --- | --- |
| Thẻ | Campaigns, Households reached (đếm hộ không trùng), Redemption rate %, Bought again % |
| Thanh ngang | Redemption rate % theo `campaign_type` |
| Thanh ngang | Bought again % theo `campaign_type`, tách riêng vì khác mẫu số |
| Thanh ngang | Redemption rate % theo `age_desc`, lọc `has_demographics = 1`, xếp theo tuổi |
| Bảng | Campaign, loại, ngày bắt đầu, ngày kết thúc, số hộ, Redemption rate % |

Không tính hiệu quả doanh số cho từng campaign, vì các campaign chạy chồng nhau.

### Kiểm tra phần 1

Không đặt bộ lọc nào, rồi so DAX với SQL chạy trên `wh_fmcg`. Lệch thì tìm nguyên nhân, đừng sửa số cho khớp.

```sql
select
    sum(cast(sales_value as float)) as promo_sales,
    sum(cast(baseline_sales_value as float)) as baseline,
    sum(cast(incremental_sales_value as float)) as incremental,
    sum(cast(regular_sales_value as float)) - sum(cast(sales_value as float)) as discount_given,
    sum(cast(baseline_regular_sales_value as float)) - sum(cast(baseline_sales_value as float)) as baseline_discount
from gold.fct_promo_uplift
where is_uplift_scope = 1 and baseline_status = 'ok';
```

- `promo_sales = baseline + incremental`
- `Extra discount = discount_given - baseline_discount`
- `Return per $1 = incremental / (discount_given - baseline_discount)`, khoảng 1.27 cho toàn kỳ
- Redemption rate % khoảng 12.3%, Bought again % khoảng 47.2%
- Chụp từng trang, xem có chữ bị cắt, biểu đồ trống hay bộ lọc còn sót không (báo cáo cũ từng bị kẹt ở NUTRITION)

**Dừng ở đây, chờ tôi xem.**

## Phần 2: thêm dữ liệu ở dbt

Làm từng mục một. Với mỗi mục: nói cách làm, ước lượng số dòng, chờ tôi đồng ý. Hỏi trước khi chạy `dbt build`. Cập nhật `docs/model-design.md` và thêm test theo `CLAUDE.md`.

1. **Cột mới trong `fct_promo_uplift`**
   - `promo_type`: `Display + mailer`, `Display only`, `Mailer only`, `Other`.
   - `discount_tier`: theo `(regular_sales_value - sales_value) / regular_sales_value`, gồm `0-10%`, `10-20%`, `20-30%`, `Over 30%`. Dòng không bán được gì thì ghi `No sales`, không giấu đi. Các dòng này không biết mức giảm giá, nên uplift theo mức giảm giá sẽ cao hơn thực tế. Báo cho tôi biết phần này lớn bao nhiêu.
2. **Cột mới trong `dim_household`**: `age_group` (19-34, 35-54, 55+), `income_group` (Under 35K, 35-74K, 75K+), và cột số để xếp thứ tự. Giữ cột gốc.
3. **`weeks_since_start` trong `fct_coupon_redemptions`**: từ `start_day` của campaign tới `redemption_day`, tuần đầu là 1.
4. **`fct_post_promo`**: doanh số sau khuyến mãi so với baseline.
   - Một đợt là các tuần khuyến mãi liền nhau của cùng sản phẩm và cửa hàng. Chỉ lấy đợt có baseline và trong phạm vi uplift.
   - Lấy tuần -2, -1 và +1 tới +4. Dừng khi gặp khuyến mãi tiếp theo, tuần thiếu dữ liệu khuyến mãi, hoặc quá tuần 101.
   - Tuần không bán được gì phải tính là 0, không được bỏ.
   - Bảng chi tiết có thể rất lớn. Đếm trước, rồi đề xuất gộp theo `commodity_desc`, `brand`, `promo_type`, tuần.
5. **`fct_manufacturer_buyers`**: hộ mới của từng nhà sản xuất.
   - Một dòng là một hộ, một nhà sản xuất, một tuần có mua.
   - `is_new` = 1 nếu 26 tuần trước đó hộ chưa mua nhà sản xuất này. Chỉ tính từ tuần 27. Hộ xuất hiện trong dữ liệu chưa đủ 26 tuần thì để NULL, vì không biết là mới thật hay mới vào dữ liệu.
   - `promo_type` của lần mua đầu, không có khuyến mãi thì ghi `No promotion`, không có dữ liệu thì ghi `Unknown`.
   - `purchases_next_12w`: số tuần có mua lại trong 12 tuần sau, NULL nếu chưa đủ 12 tuần dữ liệu.
   - Thêm `dim_manufacturer` để lọc cả bảng này và `dim_product`.

## Phần 3: phần còn thiếu và trang New customers

Thêm bảng mới vào model, tạo quan hệ một chiều từ dim sang fact, rồi làm:

- **Overview và Uplift:** slicer Promotion type. Hai bảng Cut or rework và Repeat thêm `promo_type`, `discount_tier`.
- **Uplift:** heatmap Return per $1 theo `promo_type` và `discount_tier`; đường tuần -2 tới +4 với baseline = 100; thẻ Post-promo dip, Net incremental, Pull-forward rate.
- **Campaigns & coupons:** When coupons are used theo `weeks_since_start`; thẻ Peak week, Used by week 4.
- **New customers:** slicer `dim_manufacturer`, chọn một nhà sản xuất.
  - Thẻ: Buying households, New households, New household share, Discount per new household, Second purchase, Active in latest month.
  - Cột chồng: hộ cũ và hộ mới theo tháng.
  - Thanh ngang: mua lần 1, 2, 3, từ 4 lần, trong 12 tuần.
  - Thanh ngang: Discount per new household theo `promo_type`.
  - Ma trận `age_group` và `income_group`, ghi kèm số hộ.
  - Discount per new household = Discount given từ tuần 27 của nhà sản xuất đó / số hộ mới mua lúc có khuyến mãi. Mô tả của measure phải ghi rõ: gồm cả tiền giảm cho khách cũ, không gồm chi phí quảng cáo.

Kiểm tra: hộ mới cộng hộ cũ cộng hộ chưa xác định bằng tổng hộ mỗi tháng, ma trận tuổi và thu nhập cộng lại không quá 801 hộ.
