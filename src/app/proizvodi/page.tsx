import { ProductDto } from "@/app/api/products/route";
import ProductCard from "@/components/ProductCard";

export default async function ProizvodiPage() {
    const res = await fetch(`${process.env.API_URL}/api/products`, { cache: "no-store" });
    const products = (await res.json()) as ProductDto[];

    return (
        <main className="mx-auto max-w-3xl p-6">
            <h1 className="mb-4 text-2xl font-bold">Proizvodi</h1>
            <div className="grid gap-4 sm:grid-cols-2">
                {products.map((p) => (
                    <ProductCard key={p.id} name={p.name} price={p.price} category={p.category} />
                ))}
            </div>
        </main>
    );
}
