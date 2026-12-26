import { ProductDto } from "@/app/api/products/route";
import ProductCard from "@/components/ProductCard";

export default async function ProizvodiPage() {
    // ZAHTEV 4: učitati proizvode sa /api/products (preko API_URL, bez keširanja)


    return (
        <main className="mx-auto max-w-3xl p-6">
            <h1 className="mb-4 text-2xl font-bold">Proizvodi</h1>
            <div className="grid gap-4 sm:grid-cols-2">
                {/* ZAHTEV 5: svaki proizvod prikazati komponentom ProductCard */}
            </div>
        </main>
    );
}
