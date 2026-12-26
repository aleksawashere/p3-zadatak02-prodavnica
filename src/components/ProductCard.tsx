type Props = {
    name: string;
    price: number;
    category: string;
};

export default function ProductCard({ name, price, category }: Props) {
    return (
        <div className="rounded-lg border p-4 shadow-sm">
            <h2 className="text-lg font-semibold">{name}</h2>
            <p className="text-sm text-gray-500">{category}</p>
            <p className="mt-2 font-bold">{price} RSD</p>
        </div>
    );
}
