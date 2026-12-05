import tkinter as tk
from PIL import Image, ImageTk
import PIL
from numpy import var
Sprite = None

def CrearVentana():

    print("hola mundo \n aqui tu ventana \n (no hay nada) \n")
    root = tk.Tk()
    root.title("Ventana de prueba")
    root.geometry("640x480")
    root.mainloop()
    Sprite = ImageTk.PhotoImage(Image.open("./sprite.jpg"))
    tk.Label(root, image=Sprite).pack()
    tk.Label(root, text="Hola mundo").pack()
CrearVentana()