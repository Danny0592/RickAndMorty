import SwiftUI
import UIKit

actor CacheImagenes {
    static let compartido = CacheImagenes()
    private let cache = NSCache<NSString, UIImage>()
    
    private init() {
        cache.countLimit = 200
        cache.totalCostLimit = 50 * 1024 * 1024
    }
    
    func imagen(para clave: String) -> UIImage? {
        cache.object(forKey: clave as NSString)
    }
    
    func guardar(_ imagen: UIImage, para clave: String) {
        cache.setObject(imagen, forKey: clave as NSString)
    }
}

struct VistaImagenCacheada: View {
    let url: String
    
    @State private var imagen: UIImage?
    @State private var cargando = true
    
    var body: some View {
        Group {
            if let imagen = imagen {
                Image(uiImage: imagen)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else if cargando {
                Rectangle()
                    .fill(Color(.systemGray5))
                    .overlay(ProgressView())
            } else {
                Rectangle()
                    .fill(Color(.systemGray5))
                    .overlay(
                        Image(systemName: "photo")
                            .foregroundColor(.secondary)
                    )
            }
        }
        .task {
            await cargarImagen()
        }
    }
    
    private func cargarImagen() async {
        guard let urlValida = URL(string: url) else {
            cargando = false
            return
        }
        
        let cache = CacheImagenes.compartido
        if let imagenCacheada = await cache.imagen(para: url) {
            imagen = imagenCacheada
            cargando = false
            return
        }
        
        do {
            let (data, _) = try await URLSession.shared.data(from: urlValida)
            if let uiImage = UIImage(data: data) {
                await cache.guardar(uiImage, para: url)
                imagen = uiImage
            }
        } catch {
            RegistradorEstructurado.registrar(
                mensaje: "Error cargando imagen: \(url) - \(error.localizedDescription)",
                nivel: .advertencia
            )
        }
        cargando = false
    }
}
