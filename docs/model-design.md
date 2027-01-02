# Thiết kế model Silver và Gold

30 thg 12, 2026 · @Đình Hải

Silver giữ đủ mọi cột của nguồn, Gold mang chi tiết đó tới Power BI để DA tự tìm pattern. Tính toán chỉ thêm cột, không bỏ dòng.

## Nguyên tắc

- **Staging giữ đủ cột và đủ dòng của nguồn**, chỉ đổi tên và đổi kiểu. Ngoại lệ duy nhất là `coupon`: 1.824 key có dòng giống hệt nhau thì bỏ dòng thừa.
- **Ngoài phạm vi thì gắn cờ, không xóa.** Ví dụ xăng dầu, tuần 1-16, cửa hàng không có dữ liệu khuyến mãi.
- **Gộp hay tính toán làm ở intermediate**, để lúc nào cũng quay lại staging xem được dòng gốc.
- Muốn bỏ một cột nào thì phải ghi lý do ở đây trước.

## Silver

Staging, mỗi bảng nguồn một model:

| Model | Một dòng là | Ghi chú |
| --- | --- | --- |
| `stg_transactions` | sản phẩm trong giỏ hàng | Đã làm, đủ 12 cột nguồn. Incremental theo tuần |
| `stg_promotions` | dòng gốc của `causal_data` | Giữ `display`, `mailer` và cả các dòng lặp key. Incremental theo tuần |
| `stg_products` | sản phẩm | Giữ `MANUFACTURER`, ngành, nhóm, nhóm con, brand, quy cách |
| `stg_households` | hộ có thông tin nhân khẩu | 801 hộ |
| `stg_campaigns` | campaign | Giữ đủ cột: kiểu campaign (TypeA, TypeB, TypeC), ngày bắt đầu, ngày kết thúc |
| `stg_campaign_households` | hộ được nhận campaign |  |
| `stg_coupons` | coupon + sản phẩm + campaign | Bỏ dòng giống hệt nhau |
| `stg_coupon_redemptions` | một lần dùng coupon |  |

Hai bảng đầu là incremental, còn lại nhỏ nên để view.

Intermediate, phần gộp và tính toán:

| Model | Một dòng là | Làm gì |
| --- | --- | --- |
| `int_promotions` | sản phẩm + cửa hàng + tuần | Gộp key lặp: `display_code`, `mailer_code`, `has_display`, `has_mailer`. Incremental theo tuần |
| `int_sales_weekly` | sản phẩm + cửa hàng + tuần | Doanh số, số lượng, từng loại giảm giá, số giỏ, số hộ |
| `int_store_week_coverage` | cửa hàng + tuần | Có dữ liệu khuyến mãi hay không, và số sản phẩm khuyến mãi (`promoted_product_count`) để thấy tuần thiếu dữ liệu |
| `int_promo_baseline` | dòng khuyến mãi | Doanh số tuần đó, baseline theo tiền, theo giá gốc và theo số lượng, lý do nếu không tính được. Để `table`, vì load lại một tuần làm đổi baseline của 8 tuần sau đó |

**Gộp mã vị trí.** Key chỉ có một mã thì giữ đúng mã đó, không có thì `0`. Key có nhiều mã khác nhau thì ghi `M` (nhiều vị trí), xem từng mã ở `stg_promotions`. Có 15.245 key bị lặp trên gần 36,8 triệu dòng, nhưng chỉ 9 key có nhiều mã khác nhau, đều là mailer `A` và `D`.

```sql
case
    when max(nullif(display, '0')) is null then '0'
    when min(nullif(display, '0')) = max(nullif(display, '0')) then max(nullif(display, '0'))
    else 'M'
end as display_code
```

## Gold

| Bảng | Một dòng là | Dùng để |
| --- | --- | --- |
| `fct_sales` | sản phẩm trong giỏ hàng | DA tự tìm pattern: đủ hộ, giỏ, ngày, giờ, số lượng, từng loại giảm giá, mã vị trí, trạng thái khuyến mãi, cờ DQ-04, DQ-05, DQ-06 |
| `fct_promo_uplift` | sản phẩm + cửa hàng + tuần có khuyến mãi | Câu 1-3: doanh số, baseline, baseline theo giá gốc, phần tăng thêm, % giảm giá, mã vị trí |
| `fct_campaign_households` | hộ được nhận campaign | Câu 4: bao nhiêu hộ nhận mà không dùng coupon |
| `fct_coupon_redemptions` | một lần dùng coupon | Câu 4: ai dùng, khi nào |
| `bridge_coupon_product` | coupon + sản phẩm + campaign | Câu 4: có mua lại sản phẩm của coupon không |
| `dim_product` | sản phẩm | Nhà sản xuất, ngành, nhóm, nhóm con, brand, quy cách, cờ xăng dầu (`sub_commodity_desc` = `GASOLINE-REG UNLEADED`). `DEPARTMENT`, `COMMODITY_DESC`, `SUB_COMMODITY_DESC` trống ghi “Unknown” |
| `dim_store` | cửa hàng | Có dữ liệu khuyến mãi hay không, tuần đầu và cuối |
| `dim_household` | hộ | Đủ 2.500 hộ, hộ không có nhân khẩu ghi “Unknown” |
| `dim_campaign` | campaign | Kiểu campaign (TypeA, TypeB, TypeC), ngày bắt đầu, ngày kết thúc |
| `dim_coupon` | coupon + campaign | Nối `fct_coupon_redemptions` với `bridge_coupon_product` qua `coupon_key` |
| `dim_date` | ngày | Tuần, tháng, ngày bắt đầu tuần |
| `dim_week` | tuần | Nối `fct_promo_uplift` theo `week_no`: ngày đầu và cuối tuần, tháng, cờ tuần tính uplift |
| `dim_display`, `dim_mailer` | mã vị trí | Nghĩa của mã, ví dụ 3 = đầu kệ trước, D = trang bìa. Lấy từ dbt seed, có thêm dòng `M` |

Trạng thái khuyến mãi trong `fct_sales` có ba giá trị: có, không, và không biết (cửa hàng hoặc tuần không có dữ liệu).

Brand trong dữ liệu chỉ có hai giá trị là National và Private, nên muốn so “hãng” thì phải dùng nhà sản xuất. Nhà sản xuất là mã số, không có tên thật.

ROI dùng seed `promo_assumptions` (ngành hàng, margin, chi phí khuyến mãi theo % doanh số). Đây là số giả định. `fct_promo_uplift` lưu `incremental_margin_value` và `promo_cost_value`, cả hai NULL khi chưa đủ dữ liệu baseline. ROI tính từ tổng trong Power BI, không lưu trong bảng.

`bought_again` = 1 nếu từ ngày hôm sau đến hết 56 ngày sau khi dùng coupon, hộ đó mua bất kỳ sản phẩm nào của coupon (cùng `coupon_upc` và `campaign_id`), không cần đúng món đã mua lúc dùng. 0 nếu không mua. NULL nếu ngày dùng + 56 vượt quá ngày cuối có dữ liệu.

Gold để `table`, chạy lại hết mỗi lần. Chậm quá mới đổi sang incremental.

## Chỗ dễ sai

- **Baseline** = tổng doanh số các tuần không khuyến mãi / số tuần không khuyến mãi, trong 8 tuần trước. Tuần không bán được gì thì không có dòng nào, nên dùng `AVG` sẽ ra số quá cao.
- **Baseline theo giá gốc** (`baseline_regular_sales_value`) tính y như baseline, nhưng trên doanh số giá gốc. Tuần không khuyến mãi vẫn giảm giá khoảng 14%, nên cột này cho biết tuần khuyến mãi giảm thêm bao nhiêu so với bình thường.
- **Dưới 4 tuần không khuyến mãi** thì baseline để trống và ghi “chưa đủ dữ liệu”, dòng vẫn giữ.
- **Khuyến mãi mà không bán được gì** vẫn phải có trong `fct_promo_uplift` với doanh số 0. Bỏ đi thì uplift đẹp hơn thực tế. Vì vậy bảng này rất lớn, tối đa gần 36,8 triệu dòng.
- **Sản phẩm mới bán lần đầu** trong 8 tuần đó có baseline thấp giả, nên cần thêm cờ sản phẩm mới.
- **Uplift %** = tổng phần tăng / tổng baseline, tính trong Power BI. Không lấy trung bình % từng dòng.
- **Tổng `fct_sales` phải bằng `stg_transactions`**, cả số dòng lẫn doanh số. Đây là test bắt lỗi join bị nhân dòng.
- **Coupon và sản phẩm**: một coupon áp dụng cho nhiều sản phẩm, nên đếm lượt dùng trước rồi mới join.

## Độ phủ của baseline

Tính ngày 31/12/2026 bằng DuckDB trên file gốc: tuần 17-101, bỏ xăng dầu, 33.427.968 dòng khuyến mãi.

- **Tính được baseline:** 81,1% số dòng, 79,1% doanh số khuyến mãi. Báo cáo phải ghi rõ phần không tính được.
- **Dữ liệu rất thưa:** chỉ 1,4% dòng khuyến mãi có bán được hàng, và 97% baseline tính được bằng 0. Doanh số chỉ đến từ 2.500 hộ, nên 0 nghĩa là không hộ nào trong mẫu mua.
- **Vì vậy chỉ xem uplift trên tổng**, theo ngành hàng hoặc loại khuyến mãi. Không xếp hạng từng sản phẩm ở từng cửa hàng.

## Thứ tự làm

1. `stg_promotions`, `stg_products`
2. `int_promotions`, `int_sales_weekly`, `int_store_week_coverage`
3. `dim_product`, `dim_store`, `dim_date`, `dim_week`, `dim_display`, `dim_mailer`
4. `fct_sales`, để DA có dữ liệu chi tiết sớm
5. `int_promo_baseline`, `fct_promo_uplift`, seed `promo_assumptions`, rồi trang report đầu tiên
6. Phần coupon (có `dim_coupon`), campaign và `dim_household`

## Cần kiểm tra hoặc chốt

- [x] Bao nhiêu % dòng khuyến mãi có dưới 4 tuần không khuyến mãi: 18,9% số dòng, 20,9% doanh số khuyến mãi. Giữ quy tắc 4 trong 8 tuần
- [ ] `fct_promo_uplift` có giữ các dòng mà cả doanh số và baseline bằng 0 hay không (khoảng 26 triệu dòng, không làm đổi tổng uplift)
- [x] Chi phí khuyến mãi giả định 5% doanh số, margin giả định 25%, tạm dùng chung cho mọi ngành hàng (chốt 31/12)
- [x] “Mua lại”: mua bất kỳ sản phẩm nào của coupon, từ ngày hôm sau đến hết 56 ngày (chốt 31/12)
