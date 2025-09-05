create database music_store_data;
USE music_store_data;
# NOW ADD ALL 11 TABLES IN THE DATABASE USING TABLE IMPORT WIZARD AND PROCEED FOR ANALYSIS.
# set 1 -easy questions

-- 1. Who is the senior most employee based on job title?

select * from employee
order by levels desc 
limit 1;

-- 2. Which countries have the most Invoices?

select billing_country, count(billing_country) from invoice
group by billing_country
limit 1;

-- 3. What are top 3 values of total invoice?

select total from invoice
order by total desc
limit 3;

/* 4. Which city has the best customers? We would like to throw a promotional Music
Festival in the city we made the most money. Write a query that returns one city that
has the highest sum of invoice totals. Return both the city name & sum of all invoice
totals.*/


select billing_city,sum(total) as invoice_total from invoice
group by billing_city
order by invoice_total desc;


/* 5. Who is the best customer? The customer who has spent the most money will be
declared the best customer. Write a query that returns the person who has spent the
most money.*/

select customer.customer_id, customer.first_name, customer.last_name, sum(invoice.total) as total_sale 
from customer
join invoice on customer.customer_id = invoice.customer_id
group by customer.customer_id, customer.first_name, customer.last_name
order by total_sale desc
limit 1;

# SET-2 MODERATE QUESTIONS 

/*1. Write query to return the email, first name, last name, & Genre of all Rock Music
listeners. Return your list ordered alphabetically by email starting with A.*/

SELECT distinct email, first_name, last_name 
from customer
join invoice on customer.customer_id = invoice.customer_id
join invoice_line on invoice.invoice_id = invoice_line.invoice_id
where invoice_line.track_id in (
select track_id from track 
join genre on genre.genre_id = track.genre_id
where genre.name like 'Rock'
)
order by email;


/* 2. Lets invite the artists who have written the most rock music in our dataset. Write a
query that returns the Artist name and total track count of the top 10 rock bands.*/


select artist.artist_id, artist.name, count(artist.artist_id) as no_of_songs  from artist
join album on album.artist_id = artist.artist_id
join track on track.album_id = album.album_id
join genre on track.genre_id = genre.genre_id
where genre.name like 'Rock' 
group by artist.name, artist.artist_id
order by no_of_songs desc
limit 10;

/* 3. Return all the track names that have a song length longer than the average song length.
Return the Name and Milliseconds for each track. Order by the song length with the
longest songs listed first.*/

select name, milliseconds from track
where milliseconds > 
(select avg(milliseconds) from track)
order by milliseconds desc;



/*  SET- 3 ADVANCED QUESTION */

/* 1. Find how much amount spent by each customer on artists? Write a query to return
customer name, artist name and total spent. */

with best_selling_artist as (
select artist.artist_id as artist_id, artist.name as artist_name,
sum( invoice_line.unit_price * invoice_line.quantity) as total_sale from invoice_line
join track on invoice_line.track_id = track.track_id
join album on album.album_id =track.album_id
join artist on artist.artist_id = album.artist_id
group by 1,2
order by 3 desc
limit 1
)
select customer.first_name, sum(invoice_line.unit_price * invoice_line.quantity) as amount_spend, bsa.artist_name from invoice
join invoice_line on invoice.invoice_id = invoice_line.invoice_id
join track on invoice_line.track_id = track.track_id
join customer on customer.customer_id = invoice.customer_id
join album on album.album_id =track.album_id
join best_selling_artist bsa on bsa.artist_id = album.artist_id
group by 1,3
order by 2 desc;


/* 2. We want to find out the most popular music Genre for each country. We determine the
most popular genre as the genre with the highest amount of purchases. Write a query
that returns each country along with the top Genre. For countries where the maximum
number of purchases is shared return all Genres */


WITH popular_genre AS (
    SELECT 
        c.country,
        g.genre_id,
        g.name AS genre_name,
        COUNT(il.quantity) AS purchases,
        ROW_NUMBER() OVER (
            PARTITION BY c.country
            ORDER BY COUNT(il.quantity) DESC
        ) AS RowNo
    FROM invoice_line il
    JOIN invoice i ON i.invoice_id = il.invoice_id
    JOIN customer c ON c.customer_id = i.customer_id
    JOIN track t ON t.track_id = il.track_id
    JOIN genre g ON g.genre_id = t.genre_id
    GROUP BY c.country, g.genre_id, g.name
    order by 1 asc, 4 desc
)
SELECT *
FROM popular_genre
WHERE RowNo = 1;


with recursive
	sales_per_country as(
		select count(*) as purchases_per_genre, c.country, g.name, g.genre_id
        from invoice_line il
        JOIN invoice i ON i.invoice_id = il.invoice_id
		JOIN customer c ON c.customer_id = i.customer_id
		JOIN track t ON t.track_id = il.track_id
		JOIN genre g ON g.genre_id = t.genre_id
        group by 2,3,4
        order by 2
), 
max_genre_per_country as (select max(purchases_per_genre) as max_genre_number, country
	from sales_per_country
    group by 2 
    order by 2
)
select sales_per_country.* from sales_per_country
join max_genre_per_country on sales_per_country.country = max_genre_per_country.country
where sales_per_country.purchases_per_genre = max_genre_per_country.max_genre_number;



/* 3. Write a query that determines the customer that has spent the most on music for each
country. Write a query that returns the country along with the top customer and how
much they spent. For countries where the top amount spent is shared, provide all
customers who spent this amount. */
WITH RECURSIVE 
	customter_with_country AS (
		SELECT customer.customer_id,first_name,last_name,billing_country,SUM(total) AS total_spending
		FROM invoice
		JOIN customer ON customer.customer_id = invoice.customer_id
		GROUP BY 1,2,3,4
		ORDER BY 2,3 DESC),

	country_max_spending AS(
		SELECT billing_country,MAX(total_spending) AS max_spending
		FROM customter_with_country
		GROUP BY billing_country)

SELECT cc.billing_country, cc.total_spending, cc.first_name, cc.last_name, cc.customer_id
FROM customter_with_country cc
JOIN country_max_spending ms
ON cc.billing_country = ms.billing_country
WHERE cc.total_spending = ms.max_spending
ORDER BY 1;
