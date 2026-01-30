create database Homework_session11_03;
-- create table
create table products(
	product_id serial primary key,
	product_name varchar(100),
	stock int,
	price numeric(20,2)
);
create table orders(
	order_id serial primary key,
	customer_name varchar(100),
	total_amount numeric(20,2),
	created_at timestamp default now()
);
create table order_items(
	order_item_id serial primary key,
	order_id int references orders(order_id),
	product_id int references products(product_id),
	quantity int,
	subtotal numeric(20,2)
);
-- insert data
insert into products (product_name, stock, price) values
('iPhone 15 Pro', 50, 25000000),
('Samsung Galaxy S24', 40, 22000000),
('MacBook Air M3', 15, 28000000),
('Sony WH-1000XM5', 30, 8500000),
('iPad Pro M2', 20, 21000000),
('Logitech MX Master 3S', 100, 2500000),
('Dell XPS 15', 10, 45000000),
('AirPods Pro Gen 2', 60, 5500000),
('Kindle Paperwhite 5', 25, 3800000),
('Apple Watch Series 9', 35, 10500000);

-- Viết Transaction thực hiện toàn bộ quy trình đặt hàng cho khách "Nguyen Van A"
create or replace procedure order_process(
	p_customer_name varchar,
	p_product_id_01 int,
	p_product_id_02 int,
	p_quantity_01 int,
	p_quantity_02 int
)
language plpgsql
as $$
declare
	v_order_id int;
	v_stock_01 int;
	v_stock_02 int;
	v_price_01 numeric;
	v_price_02 numeric;
begin
	-- Mua 2 sản phẩm
	select stock, price into v_stock_01, v_price_01
	from products where product_id = p_product_id_01 for update;
	if not found then
		raise notice 'Không tìm thấy sản phẩm 1!';
	end if;
	select stock, price into v_stock_02, v_price_02
	from products where product_id = p_product_id_02 for update;
	if not found then
		raise exception 'Không tìm thấy sản phẩm 2!';
	end if;
	-- Kiểm tra tồn kho
	if v_stock_01 < p_quantity_01 or v_stock_02 < p_quantity_02 then
		raise exception 'Tồn kho không đủ sản phẩm!';
	end if;
	-- Tạo bản ghi trong orders
	insert into orders(customer_name, total_amount) values
	(p_customer_name, (p_quantity_01 * v_price_01) + (p_quantity_02 * v_price_02))
	returning order_id into v_order_id;
	-- Thêm chi tiết sản phẩm vào order_items
	insert into order_items(order_id, product_id, quantity, subtotal) values
	(v_order_id, p_product_id_01, p_quantity_01, v_price_01 * p_quantity_01);
	update products set stock = stock - p_quantity_01 where product_id = p_product_id_01;
	insert into order_items(order_id, product_id, quantity, subtotal) values
	(v_order_id, p_product_id_02, p_quantity_02, v_price_02 * p_quantity_02);
	update products set stock = stock - p_quantity_02 where product_id = p_product_id_02;
	commit;
exception
	when others then
		rollback;
		raise notice 'Đã xảy ra lỗi!';
end;
$$;
select * from orders;
select * from order_items;
-- Đặt hàng thành công
call order_process('Nguyen Van A', 1, 2, 2, 3);
-- Giảm tồn kho của một sản phẩm xuống 0, sau đó chạy Transaction đặt hàng
update products set stock = 0 where product_id = 2;
call order_process('Nguyen Van A', 1, 2, 2, 1);
-- Kiểm tra kết quả khi có và không có Transaction
select * from orders;
-- Da xay ra loi!