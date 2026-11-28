module Discountable
  def discount_percent
    0
  end

  def apply_discount(amount)
    (amount - amount * discount_percent / 100.0).round(2)
  end
end

module Countable
  def counter
    @counter ||= 0
  end

  def register
    @counter = counter + 1
  end
end


class FoodPlace
  extend Countable

  CURRENCY = "грн"

  attr_reader :name, :menu
  attr_accessor :address

  # Конструктор
  def initialize(name, address, menu = {})
    self.name = name
    @address = address
    @menu = menu
    @current_order = []
    @revenue = 0.0
    self.class.register
  end

  def name=(value)
    raise ArgumentError, "Назва закладу не може бути порожньою" if value.to_s.strip.empty?
    @name = value.to_s.strip
  end

  def take_order(*dishes)
    dishes.each do |dish|
      if @menu.key?(dish)
        @current_order << dish
      else
        puts "  У меню «#{name}» немає страви «#{dish}»"
      end
    end
    @current_order.dup
  end

  def calculate_bill
    subtotal = order_subtotal
    (subtotal + service_fee(subtotal)).round(2)
  end

  def close_bill
    bill = calculate_bill
    @revenue += bill
    @current_order.clear
    bill
  end

  def cook_signature_dish
    "У закладі «#{name}» фірмова страва не визначена"
  end

  def richer_than?(other)
    revenue > other.revenue
  end

  def to_s
    "#{self.class.kind}: «#{name}», адреса: #{address}"
  end

  def self.kind
    "Заклад харчування"
  end

  protected

  def revenue
    @revenue
  end

  private

  def order_subtotal
    @current_order.sum { |dish| @menu[dish] }
  end

  def service_fee_percent
    0
  end

  def service_fee(amount)
    amount * service_fee_percent / 100.0
  end
end


class Cafe < FoodPlace
  include Discountable

  attr_accessor :wifi

  def initialize(name, address, menu = {}, wifi: true)
    super(name, address, menu)
    @wifi = wifi
  end

  def self.kind
    "Кав'ярня (#{super})"
  end

  def discount_percent
    10
  end

  def calculate_bill
    apply_discount(super)
  end

  def cook_signature_dish
    "Фірмова страва кав'ярні «#{name}»: капучино з карамельним сиропом"
  end

  def brew(kind = "еспресо")
    "Заварено: #{kind}"
  end
end

class Restaurant < FoodPlace
  def initialize(name, address, menu = {}, tables: 10)
    super(name, address, menu)
    @tables = tables
    @reserved = []
  end

  def self.kind
    "Ресторан (#{super})"
  end

  def cook_signature_dish
    "Фірмова страва ресторану «#{name}»: стейк рибай із соусом пеппер"
  end

  def reserve_table(number)
    if number < 1 || number > @tables
      "Столика №#{number} не існує (усього столиків: #{@tables})"
    elsif @reserved.include?(number)
      "Столик №#{number} уже заброньовано"
    else
      @reserved << number
      "Столик №#{number} заброньовано"
    end
  end

  private

  def service_fee_percent 
        10
  end
end

class FastFood < FoodPlace
  def self.kind
    "Фастфуд (#{super})"
  end

  def take_order(*dishes)
    order = super
    puts "  [Фастфуд] Замовлення пакується: #{order.join(', ')}"
    order
  end

  def calculate_bill
    bill = super
    @current_order.size >= 3 ? (bill * 0.9).round(2) : bill
  end

  def cook_signature_dish
    "Фірмовий бургер «#{name}» готовий за 3 хвилини"
  end
end

cafe_menu = { "Капучино" => 60, "Еспресо" => 45, "Чізкейк" => 95 }
rest_menu = { "Стейк рибай" => 420, "Салат Цезар" => 180, "Тірамісу" => 130 }
fast_menu = { "Бургер" => 110, "Картопля фрі" => 55, "Кола" => 40 }

puts " 1. Створення об'єктів (конструктори)"
cafe = Cafe.new("Lviv Coffee", "пр. Свободи, 1", cafe_menu, wifi: true)
restaurant = Restaurant.new("Дубовий гай", "вул. Ринок, 5", rest_menu, tables: 12)
fast_food = FastFood.new("Burger Fast", "вул. Шевченка, 20", fast_menu)
places = [cafe, restaurant, fast_food]
places.each { |pl| puts pl }

puts "\n 2. Геттери і сеттери"
puts "Назва: #{cafe.name}"
cafe.address = "пр. Свободи, 3"
puts "Нова адреса: #{cafe.address}"
begin
  cafe.name = "   "
rescue ArgumentError => e
  puts "Помилка сеттера: #{e.message}"
end
puts "Меню кав'ярні: #{cafe.menu.inspect}"
puts "Wi-Fi: #{cafe.wifi}"

puts "\n 3. Інкапсуляція: private і protected"
begin
  cafe.order_subtotal
rescue NoMethodError => e
  puts "Помилка: #{e.message}"
end
begin
  cafe.revenue
rescue NoMethodError => e
  puts "Помилка: #{e.message}"
end

puts "\n 4. Прийняти замовлення (поліморфізм, super) "
order1 = cafe.take_order("Капучино", "Чізкейк", "Піца")
puts "Замовлення кав'ярні: #{order1.join(', ')}"
order2 = restaurant.take_order("Стейк рибай", "Тірамісу")
puts "Замовлення ресторану: #{order2.join(', ')}"
order3 = fast_food.take_order("Бургер", "Картопля фрі", "Кола")
puts "Замовлення фастфуду: #{order3.join(', ')}"

puts "\n 5. Розрахувати чек (поліморфізм)"
places.each { |pl| puts "#{pl.name}: чек = #{pl.calculate_bill} #{FoodPlace::CURRENCY}" }

puts "\n 6. Фірмова страва (поліморфізм)"
places.each { |pl| puts pl.cook_signature_dish }

puts "\n 7. Виклик методу через змінну"
method_name = :calculate_bill
places.each { |pl| puts "#{pl.name}: #{pl.public_send(method_name)}" }
m = restaurant.method(:calculate_bill)
puts "Через method(): #{m.call}"
puts "send викликає навіть private-метод: #{cafe.send(:order_subtotal)}"

puts "\n 8. Особливі методи класів"
puts restaurant.reserve_table(5)
puts restaurant.reserve_table(5)
puts restaurant.reserve_table(99)
puts cafe.brew
puts cafe.brew("лате")

puts "\n 9. Модулі: include і extend"
puts "Знижка кав'ярні: #{cafe.discount_percent}%"
puts "Ресторан має apply_discount? #{restaurant.respond_to?(:apply_discount)}"
puts "Лічильники: Cafe=#{Cafe.counter}, Restaurant=#{Restaurant.counter}, FastFood=#{FastFood.counter}"
puts "FoodPlace::CURRENCY = #{FoodPlace::CURRENCY}"

puts "\n 10. Оплата чеків і protected-метод"
places.each { |pl| puts "Оплачено в «#{pl.name}»: #{pl.close_bill} #{FoodPlace::CURRENCY}" }
puts "Ресторан має більшу виручку, ніж кав'ярня? #{restaurant.richer_than?(cafe)}"

puts "\n 11. Синглтон-методи"
cafe2 = Cafe.new("Coffee Point", "вул. Липова, 7", cafe_menu)

def cafe.cook_signature_dish 
  "Лише для «#{name}»: лате з лавандою (синглтон-метод)"
end
puts cafe.cook_signature_dish
puts cafe2.cook_signature_dish   

def cafe.cook_signature_dish 
  "#{super} + оновлено"
end
puts cafe.cook_signature_dish
p cafe.singleton_methods
puts "Кав'ярень створено: #{Cafe.counter}"

puts "\n 12. Ієрархія класів"
puts "Cafe.superclass = #{Cafe.superclass}"
puts "Cafe.ancestors (3 перші) = #{Cafe.ancestors.first(3).inspect}"
puts "cafe.is_a?(FoodPlace) = #{cafe.is_a?(FoodPlace)}"
puts "cafe.instance_of?(FoodPlace) = #{cafe.instance_of?(FoodPlace)}"
puts "FoodPlace розширений Countable: #{FoodPlace.singleton_class.include?(Countable)}"