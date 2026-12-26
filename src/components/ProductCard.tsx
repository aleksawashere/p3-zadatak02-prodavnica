type Props = {
    // ZAHTEV 5: props name, price i category
    name: string;
    price: number;
    category: string;
};

export default function ProductCard(props: Props) {
    return (
        <div className="rounded-lg border p-4 shadow-sm">
            {/* ZAHTEV 5: naziv, ime kategorije i cena u dinarima (RSD) */}
            <h2 className="text-lg font-semibold">{props.name}</h2>
            <p>{props.category}</p>
            <p>{props.price} RSD</p>
        </div>
    );
}
